// 台帳の画面(発注の表の中の表・作業実績)を、検証用サーバーの実データで描いて、画像にする。
//
// 読み取りだけ(データを変更しない)。サーバーに接続できないときは中止(skip)。
// 画像は、`--dart-define=LEDGER_SCREENSHOT_DIR=<フォルダ>` を渡したときだけ PNG に書く
// (日本語は同梱の BIZ UD 明朝)。画像は目安(テストの描画。実機と書体・アイコンが違う)。
// 目的: 見本のデータでは確かめられない、番号の列・状態の列・件数の見出しの実データでの見た目を、目で確かめる。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:data_test_harness/data_test_harness.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:item/item.dart';
import 'package:loadux_lib/loadux_lib.dart';
import 'package:organization/organization.dart';
import 'package:production_plan/production_plan.dart';
import 'package:production_process/production_process.dart';
import 'package:purchasing/purchasing.dart';
import 'package:shared_master/shared_master.dart';
import 'package:work_record/work_record.dart';

const _expectDummy = bool.fromEnvironment('LEDGER_EXPECT_DUMMY');
const _shotDir = String.fromEnvironment('LEDGER_SCREENSHOT_DIR');

const _sizes = {'pc': Size(1280, 800), 'mobile': Size(390, 800)};

Future<void> _loadFonts() async {
  final jp = File(
    '../../packages/foundation/markdown_pdf/assets/fonts/BIZUDPMincho-Regular.ttf',
  );
  if (jp.existsSync()) {
    final bytes = ByteData.sublistView(jp.readAsBytesSync());
    for (final f in [
      'SkipShotJp',
      'Meiryo',
      'Yu Gothic UI',
      'Hiragino Sans',
      'Roboto',
    ]) {
      final loader = FontLoader(f)..addFont(Future.value(bytes));
      await loader.load();
    }
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null
      ? null
      : File(
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        );
  if (icons != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  if (_shotDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    Directory(_shotDir).createSync(recursive: true);
    File('$_shotDir/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

/// 横にスクロールできるものを、すべて右端へ送る。送れたものがあれば true。
bool _scrollRight(WidgetTester tester) {
  var moved = false;
  for (final e in find.byType(Scrollable).evaluate()) {
    final st = (e as StatefulElement).state as ScrollableState;
    if (st.axisDirection != AxisDirection.right) continue;
    final pos = st.position;
    if (pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent) {
      pos.jumpTo(pos.maxScrollExtent);
      moved = true;
    }
  }
  return moved;
}

/// 実際の通信を待って、描き直す(読み込み中の表示(loadux_lib)が消えるまで。最長 40 秒)。
Future<void> _settleLoading(WidgetTester tester) async {
  final loading = find.byWidgetPredicate(
    (w) => w is LoadingIndicator || w is LoadingBar,
  );
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i >= 1 && loading.evaluate().isEmpty) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets(
    '台帳の画面(発注・作業実績)を実データで画像にする',
    (tester) async {
      HttpOverrides.global = null; // flutter test は通信を止めるため、実サーバーへつなぐ
      await tester.runAsync(_loadFonts);
      final server = await tester.runAsync(TestServer.connect);
      if (server == null) {
        markTestSkipped('検証用サーバーに接続できないためテストを中止した');
        return;
      }
      final client = GraphQLClient(
        link: HttpLink(server.url, defaultHeaders: server.provider.headers),
        cache: GraphQLCache(),
      );
      // 失敗の調べのため、例外の完全なスタックをログに出す(CI のログで、どの画面・どの段階かを見る)
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        debugPrint('FlutterError: ${details.exception}\n${details.stack}');
        // 通信のクライアント(graphql)の中で、1 回の問い合わせの応答を 2 回受け取る非同期の例外が出る(画面の描画には影響しない。
        // 原因の調査は issue/20270102_0001.md)。画像を出すテストなので、この例外だけは失敗にしない。
        if (details.exception is StateError &&
            details.exception.toString().contains('Future already completed')) {
          return;
        }
        original?.call(details);
      };
      addTearDown(() => FlutterError.onError = original);
      // アプリと同じ仕組みで登録簿を作る: 各機能の registerHandlers が、サンプルの取得元と、アプリが差し込む
      // GraphQL 版(entityRepositoryOverridesProvider)を登録し、参照の選択肢(別名など)も登録する。
      final overrides = [
        ...purchasingRepositories(client),
        ...workRecordRepositories(client),
        ...itemRepositories(client),
        ...sharedMasterRepositories(client),
        ...productionPlanRepositories(client),
        ...productionProcessRepositories(client),
        ...organizationRepositories(client),
      ];
      final wired = Provider<EntityCatalog>((ref) {
        final registry = CommandHandlerRegistry();
        for (final m in <FeatureModule>[
          const PurchasingModule(),
          const WorkRecordModule(),
          const ItemModule(),
          const SharedMasterModule(),
          const ProductionPlanModule(),
          const ProductionProcessModule(),
          const OrganizationModule(),
        ]) {
          m.registerHandlers(registry, ref);
        }
        return ref.read(entityCatalogProvider);
      });
      final problems = <String>[];
      for (final s in _sizes.entries) {
        tester.view.physicalSize = s.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final screens = <String, Widget Function(EntityScope)>{
          'purchase_ledger': (scope) => EntityNestedPage(
            entityKey: 'purdetail',
            scope: scope,
            onAdd: (_) async {},
            onEdit: (_) async {},
          ),
          'work_record_ledger': (scope) => EntityListPage(
            entityKey: 'workrec',
            scope: scope,
            onOpen: (_) async {},
            onCreate: () async {},
          ),
        };
        final labelsOf = <String, EntityLabels Function(WidgetRef)>{
          'purchase_ledger': (ref) => const PurchasingModule().labelsOf(ref),
          'work_record_ledger': (ref) => const WorkRecordModule().labelsOf(ref),
        };
        for (final e in screens.entries) {
          final key = GlobalKey();
          debugPrint('段階: ${e.key} ${s.key} 開く');
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                entityRepositoryOverridesProvider.overrideWithValue(overrides),
              ],
              child: Consumer(
                builder: (context, ref, _) => MaterialApp(
                  theme: ThemeData(fontFamily: 'SkipShotJp'),
                  home: RepaintBoundary(
                    key: key,
                    child: Scaffold(
                      body: e.value(
                        EntityScope(
                          catalog: ref.read(wired),
                          labels: labelsOf[e.key]!(ref),
                          strings: EntityScreenLocale.ja.buildSync(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await _settleLoading(tester);
          debugPrint('段階: ${e.key} ${s.key} 読み込み済み');
          expect(
            tester.takeException(),
            isNull,
            reason: '${e.key}(${s.key})で例外',
          );
          await _shot(tester, key, '${e.key}_${s.key}');
          // 読み込みの失敗の表示が出ていたら、画像を残したうえで、最後に失敗にする
          if (find.text('読み込めません').evaluate().isNotEmpty) {
            problems.add('${e.key}(${s.key}): 読み込めません');
          }
          if (_scrollRight(tester)) {
            await tester.pump(const Duration(milliseconds: 200));
            await _shot(tester, key, '${e.key}_${s.key}_right');
          }
          // 画面を外す(仮想の時間は進めない。未完了の通信のタイムアウトが発火して、あとから届く応答と重なるため)
          await tester.pumpWidget(const SizedBox());
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(seconds: 1)),
          );
        }
      }
      // ダミーデータの作業実績(担当者・更新者の履歴 ID を入れてある)が、名称つきで読めること。
      // 空の DB から作った環境(CI)だけ検査する(LEDGER_EXPECT_DUMMY=true)。ほかの環境は件数を出すだけ。
      {
        final container = ProviderContainer(
          overrides: [
            entityRepositoryOverridesProvider.overrideWithValue(overrides),
          ],
        );
        addTearDown(container.dispose);
        final catalog = container.read(wired);
        final rows = await tester.runAsync(
          () => catalog.repository('workrec')!.find(take: 1000),
        );
        final withStaff = [
          for (final r in rows!)
            if (r.valueOf('staff_id').isNotEmpty) r,
        ];
        final withUpdater = [
          for (final r in rows)
            if (r.valueOf(entityUpdaterKey).isNotEmpty) r,
        ];
        debugPrint(
          '作業実績: 全 ${rows.length} 件、担当者あり ${withStaff.length} 件、更新者の名前あり ${withUpdater.length} 件',
        );
        if (_expectDummy) {
          expect(
            withStaff.length,
            greaterThanOrEqualTo(2),
            reason: '担当者のある作業実績',
          );
          expect(
            withUpdater.length,
            greaterThanOrEqualTo(2),
            reason: '更新者の名前のある作業実績',
          );
          final label = await tester.runAsync(() => catalog.options('staff'));
          expect(
            label!.any(
              (o) =>
                  o.id == withStaff.first.valueOf('staff_id') &&
                  o.label.isNotEmpty,
            ),
            isTrue,
            reason: '担当者の名称が選択肢から引ける',
          );
        }
      }
      // 通信はすべて終わっているので、ここで仮想の時間を進めて、残ったタイマー(通信の制限時間)を流す
      await tester.pump(const Duration(seconds: 30));
      expect(problems, isEmpty);
    },
    tags: 'server',
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
