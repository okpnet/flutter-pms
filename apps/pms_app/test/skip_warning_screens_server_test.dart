// スキップの警告の画面(受入実績の登録・出荷実績の登録)を、検証用サーバーの実データで描き、警告が出ることを確かめる。
//
// 読み取りだけ(データを変更しない)。サーバーに接続できないときは中止(skip)。
// 警告が出る対象は、サーバー側の用意(CI は `tools/docker/postgresql/test/ci_skip_scenario_setup.sql`)にあるものを探す。
// 画面の画像は、`--dart-define=SKIP_SCREENSHOT_DIR=<フォルダ>` を渡したときだけ PNG に書く(日本語フォントは同梱の BIZ UD 明朝)。
// 画像は目安(テストの描画。実機と書体・アイコンが違う)。
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;

import 'package:data_test_harness/data_test_harness.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:purchasing/purchasing.dart';
import 'package:trade_shipping/trade_shipping.dart';

const _shotDir = String.fromEnvironment('SKIP_SCREENSHOT_DIR');

Future<List<Map<String, dynamic>>> _nodes(GraphQLClient c, String query, String field) async {
  final r = await c.query(QueryOptions(document: gql(query), fetchPolicy: FetchPolicy.noCache));
  if (r.hasException) throw r.exception!;
  return [for (final n in ((r.data?[field] as Map)['nodes'] as List)) Map<String, dynamic>.from(n as Map)];
}

Future<void> _loadFonts() async {
  final jp = File('../../packages/foundation/markdown_pdf/assets/fonts/BIZUDPMincho-Regular.ttf');
  if (jp.existsSync()) {
    final loader = FontLoader('SkipShotJp')..addFont(Future.value(ByteData.sublistView(jp.readAsBytesSync())));
    await loader.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = root == null ? null : File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  if (_shotDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    Directory(_shotDir).createSync(recursive: true);
    File('$_shotDir/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

Future<void> _pumpEdit(
  WidgetTester tester,
  GlobalKey key,
  EntityCatalog catalog,
  EntityLabels Function(WidgetRef) labels,
  String entityKey,
  Map<String, String> initialValues,
) async {
  tester.view.physicalSize = const Size(1000, 520);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          theme: ThemeData(fontFamily: 'SkipShotJp'),
          home: RepaintBoundary(
            key: key,
            child: Scaffold(
              body: EntityEditPage(
                entityKey: entityKey,
                initialValues: initialValues,
                scope: EntityScope(
                  catalog: catalog,
                  labels: labels(ref),
                  strings: EntityScreenLocale.ja.buildSync(),
                ),
                onOpenChild: (_, _, _) async {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // 実際の通信(警告の問い合わせ)を待つ
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    if (find.byKey(const ValueKey('entityWarning')).evaluate().isNotEmpty) break;
  }
  await tester.pump();
}

String _texts(WidgetTester tester) =>
    tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).take(40).toList().toString();

void main() {
  testWidgets(
    '受入実績・出荷実績の登録画面に、実データのスキップの警告が出る',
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

      // 警告が出る対象をサーバーから探す
      final purchaseId = await tester.runAsync(() async {
        final plans = await _nodes(client, '''
          query { allTransWorkPlans(first: 3000, filter: {transPurchaseDetailId: {isNull: false}, remove: {equalTo: false}}) { nodes {
            transPurchaseDetailId vWorkPlanSkipByTransWorkPlanId { skippedBefore } } } }''', 'allTransWorkPlans');
        return plans
            .where((p) => (p['vWorkPlanSkipByTransWorkPlanId'] as Map?)?['skippedBefore'] == true)
            .map((p) => p['transPurchaseDetailId'] as String)
            .firstOrNull;
      });
      final shipLineId = await tester.runAsync(() async {
        final lines = await _nodes(client, '''
          query { allTransShippingOrderDetails(first: 3000, filter: {remove: {equalTo: false}}) { nodes { transShippingOrderDetailId
            transOrderDetailByTransOrderDetailId { vOrderDetailSkipByTransOrderDetailId { hasSkip } } } } }''',
            'allTransShippingOrderDetails');
        return lines
            .where((l) =>
                ((l['transOrderDetailByTransOrderDetailId'] as Map?)?['vOrderDetailSkipByTransOrderDetailId'] as Map?)?['hasSkip'] == true)
            .map((l) => l['transShippingOrderDetailId'] as String)
            .firstOrNull;
      });
      expect(purchaseId, isNotNull, reason: '警告が出る外注の発注明細がサーバーに無い(用意の SQL を確認)');
      expect(shipLineId, isNotNull, reason: '警告が出る出荷指示がサーバーに無い(用意の SQL を確認)');

      // 受入実績の登録(発注明細を選んだ時点)
      final purchaseCatalog = EntityCatalog();
      for (final r in purchasingRepositories(client)) {
        purchaseCatalog.register(r);
      }
      final key1 = GlobalKey();
      await _pumpEdit(
        tester,
        key1,
        purchaseCatalog,
        (ref) => const PurchasingModule().labelsOf(ref),
        'purchaserec',
        {'trans_purchase_detail_id': purchaseId!},
      );
      expect(find.byKey(const ValueKey('entityWarning')), findsOneWidget, reason: '受入実績の登録画面に警告が出ない。画面の文字: ${_texts(tester)}');
      await _shot(tester, key1, 'purchase_receipt_skip_warning');

      // 出荷実績の登録(開いた時点)
      final shipCatalog = EntityCatalog();
      for (final r in tradeShippingRepositories(client)) {
        shipCatalog.register(r);
      }
      final key2 = GlobalKey();
      await _pumpEdit(
        tester,
        key2,
        shipCatalog,
        (ref) => const TradeShippingModule().labelsOf(ref),
        'actshiprecord',
        {'target': 'shipline:${shipLineId!}', 'quantity': '1'},
      );
      expect(find.byKey(const ValueKey('entityWarning')), findsOneWidget, reason: '出荷実績の登録画面に警告が出ない。画面の文字: ${_texts(tester)}');
      await _shot(tester, key2, 'shipping_record_skip_warning');
      // 画面を外し、残ったタイマーを流す(テストの終了時の検査のため)
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
      await tester.pump(const Duration(seconds: 30));
    },
    tags: 'server',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
