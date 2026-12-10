import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pms_app/services/services.dart' show rootRouterProvider;
import 'package:pms_app_example/evaluation/evaluation_panel.dart';
import 'package:pms_app_example/evaluation/model_tree.dart';
import 'package:pms_app_example/evaluation/screen_eval.dart';

import 'support/example_harness.dart';

const _schema = '''
type Query { allThings(first: Int): ThingsConnection }
type ThingsConnection { nodes: [Thing]! }
type Thing {
  """
  名称
  """
  title: String
  symbol: String
}
''';

/// 評価パネル(右端のサイドスライド)。アプリの実物のルーターに重ねて、画面のパスの追従・記録を確認する。
void main() {
  late Directory tmp;
  late ScreensStore store;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('eval_panel_');
    final screens = Directory('${tmp.path}/screens')..createSync();
    store = ScreensStore(screens)
      ..write(
        Map<String, dynamic>.from(
          buildScreenDoc(
            entry: {'id': 'auth_login', 'path': '/auth/login', 'name': 'ログイン', 'feature': 'auth_files', 'query': 'q'},
            queryText: 'query Q { allThings(first: 1) { nodes { title symbol } } }',
            schema: SchemaIndex(_schema),
            displayed: {'title'},
            screenCode: 'LG',
          ),
        ),
      );
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<ExampleHarness> pump(WidgetTester tester) async {
    final h = await ExampleHarness.start(tester);
    final key = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              RepaintBoundary(
                key: key,
                child: Consumer(
                  builder: (context, ref, _) => MaterialApp.router(routerConfig: ref.read(rootRouterProvider)),
                ),
              ),
              Positioned.fill(child: EvaluationPanel(store: store, captureKey: key)),
            ],
          ),
        ),
      ),
    );
    await h.settle();
    await tester.tap(find.text('評価'));
    await h.settle(3);
    return h;
  }

  Future<void> chooseTest(WidgetTester tester, ExampleHarness h, String name) async {
    await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, 'テスト項目(名前)'));
    await h.settle(2);
    await tester.tap(find.text(name).last);
    await h.settle(2);
  }

  List<dynamic> historyOf(String name) =>
      ((jsonDecode(store.fileOf('auth_login').readAsStringSync())['tests'] as List)
              .firstWhere((t) => (t as Map)['name'] == name) as Map)['history']
          as List;

  testWidgets('パネル: 閉じている間はタブだけ。開くと、いまの画面のファイルとプロパティのツリーを出す', (tester) async {
    await pump(tester);
    expect(find.text('画面の評価'), findsOneWidget);
    expect(find.textContaining('いまの画面: /auth/login'), findsOneWidget);
    expect(find.textContaining('画面のコード: LG'), findsOneWidget);
    expect(find.textContaining('共通列 モレ:'), findsOneWidget);
    expect(find.widgetWithText(DropdownButtonFormField<String>, '画面'), findsNothing, reason: '候補が 1 つのときは、画面の選択を出さない');
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget, reason: 'テスト項目の選択だけ');
    // モデルクラスとプロパティのチェック項目付ツリーは、閉じずに出ている
    expect(find.text('モデルクラスとプロパティのチェック項目付ツリー'), findsOneWidget);
    expect(find.textContaining('モデルクラス: Thing'), findsOneWidget);
    expect(find.textContaining('title / 名称'), findsOneWidget);
    expect(find.textContaining('symbol  (共通列)'), findsOneWidget);
  });

  testWidgets('パネル: C を記録する。履歴は追記で、コメントは付かない。NC は区分とコメントが要る', (tester) async {
    final h = await pump(tester);
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(2);
    expect(find.text('画面とテスト項目を選んでください'), findsOneWidget);

    await chooseTest(tester, h, 'プロパティ/title');
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(3);
    expect(historyOf('プロパティ/title'), hasLength(1));
    expect((historyOf('プロパティ/title').single as Map)['grade'], 'C');
    expect((historyOf('プロパティ/title').single as Map)['comment'], '');

    // NC: 区分とコメントが無いと、記録しない
    await tester.tap(find.text('NC 問題あり'));
    await h.settle(2);
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(2);
    expect(find.text('NC は、NC 区分(1 つ以上)とコメントが要ります'), findsOneWidget);
    expect(historyOf('プロパティ/title'), hasLength(1));

    await tester.tap(find.widgetWithText(FilterChip, 'モレ'));
    await tester.tap(find.widgetWithText(FilterChip, '相違'));
    await tester.enterText(find.widgetWithText(TextField, 'NC コメント(具体的な状態)'), 'ラベルが違う');
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(3);
    final hist = historyOf('プロパティ/title');
    expect(hist, hasLength(2), reason: '前の記録(C)は残る');
    expect((hist.first as Map)['grade'], 'C');
    final nc = hist.last as Map;
    expect([nc['grade'], nc['nc'], nc['comment'], nc['location']], ['NC', ['モレ', '相違'], 'ラベルが違う', '/auth/login']);
  });

  testWidgets('パネル: ツリーの行を押すとテスト項目になり、記録した結果(○ C / × NC)が行に出る', (tester) async {
    final h = await pump(tester);
    await tester.tap(find.textContaining('title / 名称'));
    await h.settle(2);
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(3);
    expect(historyOf('プロパティ/title'), hasLength(1));
    expect(find.text('○'), findsOneWidget);
    await tester.tap(find.text('NC 問題あり'));
    await h.settle(2);
    await tester.tap(find.widgetWithText(FilterChip, '不足'));
    await tester.enterText(find.widgetWithText(TextField, 'NC コメント(具体的な状態)'), '足りない');
    await tester.tap(find.text('保存(履歴に追記)'));
    await h.settle(3);
    expect(find.text('×'), findsOneWidget, reason: '最新の結果。C の記録は履歴に残る');
    expect(historyOf('プロパティ/title'), hasLength(2));
  });

  testWidgets('パネル: 評価ファイルが無い画面では、画面の選択ではなく案内を出し、ファイルがある画面へ移れる', (tester) async {
    final h = await pump(tester);
    h.container.read(rootRouterProvider).go('/auth/register');
    await h.settle(3);
    expect(find.textContaining('いまの画面: /auth/register'), findsOneWidget);
    expect(find.text('この画面の評価ファイルは、まだありません。'), findsOneWidget);
    expect(find.widgetWithText(DropdownButtonFormField<String>, '画面'), findsNothing);
    expect(find.text('モデルクラスとプロパティのチェック項目付ツリー'), findsNothing);
    await tester.tap(find.text('ログイン  /auth/login'));
    await h.settle(3);
    expect(find.textContaining('いまの画面: /auth/login'), findsOneWidget);
    expect(find.text('モデルクラスとプロパティのチェック項目付ツリー'), findsOneWidget);
    expect(find.textContaining('title / 名称'), findsOneWidget);
  });

  testWidgets('パネル: 「画面に必要」の切り替えが、ファイルに保存される', (tester) async {
    final h = await pump(tester);
    final before = jsonDecode(store.fileOf('auth_login').readAsStringSync())['model']['queries'][0]['tree'] as List;
    expect((before.first as Map)['needed'], true);
    final need = find.byTooltip('画面に必要(押して切り替え)').first;
    await tester.ensureVisible(need);
    await h.settle(1);
    await tester.tap(need);
    await h.settle(3);
    final after = jsonDecode(store.fileOf('auth_login').readAsStringSync())['model']['queries'][0]['tree'] as List;
    expect((after.first as Map)['needed'], false);
  });

  testWidgets('パネル: アプリの起動前(ルーターが無い間)は、ルーターを作らず、落ちない', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              RepaintBoundary(key: key, child: const SizedBox()),
              Positioned.fill(child: EvaluationPanel(store: null, captureKey: key)),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('評価'), findsOneWidget);
    expect(container.exists(rootRouterProvider), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('パネル: モデルクラス名・プロパティ名をクリップボードへコピーできる', (tester) async {
    final h = await pump(tester);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.tap(find.byTooltip('モデルクラス名をコピー(Thing)'));
    await h.settle(1);
    expect(copied, 'Thing');
    await tester.tap(find.byTooltip('プロパティ名をコピー(title)'));
    await h.settle(1);
    expect(copied, 'title');
    await h.settle(3);
  });
}
