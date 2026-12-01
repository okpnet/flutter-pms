import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report_designer/src/app/designer_labels.dart';
import 'package:report_designer/report_designer.dart';
import 'package:report_designer/src/view/inspector_panels.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';

import 'support/fakes.dart';

Future<DesignerViewModel> _pump(WidgetTester tester, {LabelCatalog? labels}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1700, 1000);
  addTearDown(tester.view.reset);
  late DesignerViewModel vm;
  await tester.pumpWidget(
    ReportDesignerApp(
      labels: labels ?? designerLabels(),
      viewModel: () => vm = makeViewModel(FakeFiles()),
    ),
  );
  await tester.pump();
  return vm;
}

void main() {
  testWidgets('見本の帳票が用紙に出る(固定ラベル・値・表)。画面の文字も固定ラベル(日本語)', (tester) async {
    await _pump(tester);
    expect(find.text('帳票作成'), findsOneWidget);
    expect(find.text('請求書'), findsWidgets);
    expect(find.text('株式会社サンプル'), findsOneWidget);
    expect(find.text('部品 1'), findsOneWidget);
    expect(find.text('395,000'), findsOneWidget);
    expect(find.text('2026/12/01'), findsOneWidget);
  });

  testWidgets('画面の言語を英語にすると、画面の文字だけが変わる。表示の言語を変えると帳票の文字が変わる', (tester) async {
    final vm = await _pump(tester);
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('Report Designer'), findsOneWidget);
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('請求書'), findsWidgets, reason: '帳票は表示の言語(ja)のまま');
    vm.setPreviewLanguage('en');
    await tester.pump();
    expect(find.text('Invoice'), findsWidgets);
    expect(find.text('Bill to'), findsOneWidget);
  });

  testWidgets('外から注入したラベルで、画面の文字を差し替えられる', (tester) async {
    await _pump(
      tester,
      labels: designerLabels().merge(
        LabelCatalog.fromJson({
          'labels': {
            'app.title': {'ja': '帳票デザイナー'},
          },
        }),
      ),
    );
    expect(find.text('帳票デザイナー'), findsOneWidget);
    expect(find.text('帳票作成'), findsNothing);
  });

  testWidgets('部品を足して選ぶと、右に項目が出る。値を変えると用紙に反映され、Undo で戻る', (tester) async {
    final vm = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('add-text')));
    await tester.pump();
    expect(vm.selectedId, 'e10');
    expect(find.text('e10  ·  文字'), findsOneWidget);
    // 文字の項目を変える(Enter で確定)
    final field = find.widgetWithText(TextField, '文字({変数} を使えます)');
    await tester.enterText(field, '追加した文字');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(vm.selected!.text, '追加した文字');
    expect(find.text('追加した文字'), findsWidgets);
    vm.undo();
    await tester.pump();
    expect(vm.selected!.text, 'text');
  });

  testWidgets('ラベルのタブで翻訳の漏れが見え、入力するとキーが増える', (tester) async {
    final vm = await _pump(tester);
    await tester.tap(find.text('ラベル').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('label-invoice.title')), findsOneWidget);
    final add = find.widgetWithText(TextField, 'キーを足す');
    await tester.enterText(add, 'invoice.note');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(vm.template.labelCatalog.contains('invoice.note'), isTrue);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('label-invoice.note')),
      300,
      scrollable: find.descendant(of: find.byType(LabelsPanel), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('未入力'), findsWidgets);
  });
}
