import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_designer/src/app/designer_labels.dart';
import 'package:report_designer/report_designer.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

import 'support/fakes.dart';

void main() {
  group('共通部・部', () {
    test('ヘッダー・フッターの高さとプリンタは、共通部の設定(Undo できる)。保存して開くと残る', () async {
      final files = FakeFiles();
      final vm = makeViewModel(files, initial: const ReportTemplate());
      addTearDown(vm.dispose);
      vm.setHeaderHeight(30);
      vm.setFooterHeight(-5);
      vm.setPrinterName('  Label-Zebra ');
      expect(vm.template.headerHeightMm, 30);
      expect(vm.template.footerHeightMm, 0, reason: '負は 0');
      expect(vm.template.printerName, 'Label-Zebra');
      vm.undo();
      expect(vm.template.printerName, '');
      vm.setPrinterName('Label-Zebra');
      await vm.save();
      final other = makeViewModel(files, initial: const ReportTemplate());
      addTearDown(other.dispose);
      files.nextOpen = files.texts.keys.single;
      await other.open();
      expect(other.template.headerHeightMm, 30);
      expect(other.template.printerName, 'Label-Zebra');
    });

    test('要素の部を変える(複数選択にも掛かる)。帯からはみ出すと検査が知らせる。表はデータ部だけ', () {
      final vm = makeViewModel(FakeFiles());
      addTearDown(vm.dispose);
      vm.select('e1'); // 見本のタイトル(ヘッダー部)
      expect(vm.selected!.section, ReportSection.header);
      vm.updateSelected((e) => e.copyWith(section: ReportSection.footer));
      expect(
        vm.problems.any((p) => p.kind == ReportProblemKind.outOfBand && p.elementId == 'e1'),
        isTrue,
        reason: 'ヘッダーの位置のまま、フッター部にした',
      );
      vm.undo();
      expect(vm.problems.where((p) => p.kind == ReportProblemKind.outOfBand), isEmpty);
      // 表をヘッダー部にすると、検査が知らせる
      vm.update('e6', (e) => e.copyWith(section: ReportSection.header));
      expect(vm.problems.any((p) => p.kind == ReportProblemKind.tableNotInBody), isTrue);
    });

    test('2 ページ目以降のプレビューは、見るだけ(配置の編集は 1 ページ目)', () {
      final vm = makeViewModel(
        FakeFiles(),
        initial: sampleInvoiceTemplate().copyWith(
          sampleData: {
            'items': [for (var i = 0; i < 60; i++) {'name': 'n$i'}],
          },
        ),
      );
      addTearDown(vm.dispose);
      expect(vm.pageCount, 3);
      expect(vm.isContinuationPreview, isFalse);
      vm.setPreviewPage(2);
      expect(vm.isContinuationPreview, isTrue);
      // 2 ページ目のヘッダー・フッターは同じ要素、表は続き
      expect([for (final e in vm.resolver.placedElements(2)) e.id], contains('e9'));
    });
  });

  group('画面', () {
    testWidgets('用紙の設定にヘッダー・フッターの高さとプリンタ。要素の項目に「部」', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1900, 1000);
      addTearDown(tester.view.reset);
      late DesignerViewModel vm;
      await tester.pumpWidget(
        ReportDesignerApp(
          labels: designerLabels(),
          viewModel: () => vm = makeViewModel(FakeFiles()),
        ),
      );
      await tester.pump();
      vm.select('e2');
      await tester.pump();
      expect(find.text('部'), findsWidgets);
      expect(find.text('ヘッダー部(全ページ)'), findsWidgets);
      await tester.tap(find.text('用紙').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'ヘッダー部の高さ (mm)'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'フッター部の高さ (mm)'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'ダイレクト印刷のプリンタ(共通部)'), 'Office LJ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(vm.template.printerName, 'Office LJ');
    });
  });
}
