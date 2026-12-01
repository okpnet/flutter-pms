import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_designer/src/app/designer_labels.dart';
import 'package:report_designer/report_designer.dart';
import 'package:report_designer/src/view/commit_text_field.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

import 'support/fakes.dart';

ReportElement _rect(String id, double x, double y, double w, double h) =>
    ReportElement(id: id, kind: ElementKind.rect, x: x, y: y, w: w, h: h);

DesignerViewModel _vm(List<ReportElement> els) => makeViewModel(
  FakeFiles(),
  initial: ReportTemplate(elements: els),
);

void main() {
  group('複数選択', () {
    test('選んだ順に並び、最初が基準。追加・外す・すべて選択・解除', () {
      final vm = _vm([_rect('a', 20, 20, 30, 10), _rect('b', 60, 40, 20, 10), _rect('c', 90, 70, 10, 10)]);
      addTearDown(vm.dispose);
      vm.select('b');
      vm.select('a', additive: true);
      expect(vm.selectedIds, ['b', 'a']);
      expect(vm.anchorId, 'b');
      expect(vm.isMulti, isTrue);
      expect(vm.selected, isNull, reason: '1 つだけのときの要素ではない');
      vm.select('b', additive: true); // 外す
      expect(vm.selectedIds, ['a']);
      expect(vm.anchorId, 'a');
      vm.selectAll();
      expect(vm.selectedIds, ['a', 'b', 'c']);
      vm.select(null);
      expect(vm.selectedIds, isEmpty);
    });

    test('整列: 最初に選んだ要素に、左・中央・右・上・中・下をそろえる(1 件の Undo)', () {
      final vm = _vm([_rect('a', 20, 20, 30, 10), _rect('b', 60, 40, 20, 10), _rect('c', 90, 70, 10, 30)]);
      addTearDown(vm.dispose);
      vm.select('a');
      vm.select('b', additive: true);
      vm.select('c', additive: true);
      vm.arrange(ArrangeAxis.left);
      expect(vm.template.elementById('b')!.x, 20);
      expect(vm.template.elementById('c')!.x, 20);
      vm.arrange(ArrangeAxis.right); // 基準の右端 = 50
      expect(vm.template.elementById('b')!.x, 30); // 50 - 20
      expect(vm.template.elementById('c')!.x, 40); // 50 - 10
      vm.arrange(ArrangeAxis.centerH); // 基準の中央 = 35
      expect(vm.template.elementById('b')!.x, 25);
      expect(vm.template.elementById('c')!.x, 30);
      vm.arrange(ArrangeAxis.top);
      expect(vm.template.elementById('c')!.y, 20);
      vm.arrange(ArrangeAxis.bottom); // 基準の下端 = 30
      expect(vm.template.elementById('b')!.y, 20);
      expect(vm.template.elementById('c')!.y, 0);
      vm.arrange(ArrangeAxis.middleV); // 基準の中央 = 25
      expect(vm.template.elementById('b')!.y, 20);
      expect(vm.template.elementById('c')!.y, 10);
      expect(vm.template.elementById('a')!.x, 20, reason: '基準は動かない');
      vm.undo(); // 上下中央揃えだけが戻る
      expect(vm.template.elementById('c')!.y, 0);
    });

    test('基準を変えると、整列の先が変わる。1 つだけでは整列できない', () {
      final vm = _vm([_rect('a', 20, 20, 30, 10), _rect('b', 60, 40, 20, 10)]);
      addTearDown(vm.dispose);
      vm.select('b');
      vm.select('a', additive: true); // 基準は b
      vm.arrange(ArrangeAxis.left);
      expect(vm.template.elementById('a')!.x, 60);
      expect(vm.template.elementById('b')!.x, 60);
      vm.select('a');
      expect(vm.actArrange[ArrangeAxis.left]!.canExecute, isFalse);
    });

    test('一緒に動かす・同じ変更を掛ける・複製・削除・前面。ドラッグは 1 件の Undo', () {
      final vm = _vm([_rect('a', 20, 20, 30, 10), _rect('b', 60, 40, 20, 10), _rect('c', 90, 70, 10, 10)]);
      addTearDown(vm.dispose);
      vm.select('a');
      vm.select('b', additive: true);
      vm.beginGesture('b'); // 選んだ要素の 1 つを持つと、選んだ全部が動く
      vm.dragMove(5.4, 3.6);
      vm.endGesture();
      expect(vm.template.elementById('a')!.x, 25);
      expect(vm.template.elementById('b')!.x, 65);
      expect(vm.template.elementById('b')!.y, 44);
      expect(vm.template.elementById('c')!.x, 90, reason: '選んでいないものは動かない');
      vm.undo();
      expect(vm.template.elementById('a')!.x, 20);
      expect(vm.template.elementById('b')!.y, 40);
      // 選んでいない要素を持つと、それだけを選んで動かす
      vm.beginGesture('c');
      vm.endGesture();
      expect(vm.selectedIds, ['c']);
      // 同じ変更
      vm.select('a');
      vm.select('b', additive: true);
      vm.updateSelected((e) => e.copyWith(color: '#FF0000', borderWidth: 0.5));
      expect(vm.template.elementById('a')!.color, '#FF0000');
      expect(vm.template.elementById('b')!.borderWidth, 0.5);
      expect(vm.template.elementById('c')!.color, '#000000');
      vm.undo();
      expect(vm.template.elementById('a')!.color, '#000000', reason: '2 つの変更が 1 件の Undo');
      // 複製(選んだ順)・前面・削除
      vm.duplicateSelected();
      expect(vm.template.elements.map((e) => e.id), ['a', 'b', 'c', 'e1', 'e2']);
      expect(vm.selectedIds, ['e1', 'e2']);
      vm.select('a');
      vm.select('b', additive: true);
      vm.reorderSelected(toFront: true);
      expect(vm.template.elements.map((e) => e.id), ['c', 'e1', 'e2', 'a', 'b']);
      vm.deleteSelected();
      expect(vm.template.elements.map((e) => e.id), ['c', 'e1', 'e2']);
      expect(vm.selectedIds, isEmpty);
    });

    test('大きさの変更は、1 つだけを選んでいるときだけ', () {
      final vm = _vm([_rect('a', 20, 20, 30, 10), _rect('b', 60, 40, 20, 10)]);
      addTearDown(vm.dispose);
      vm.select('a');
      vm.select('b', additive: true);
      vm.beginGesture('a');
      vm.dragResize(10, 10);
      vm.endGesture();
      expect(vm.template.elementById('a')!.w, 30);
    });
  });

  group('バーコード', () {
    test('足すと大きさが計算で決まる(1 次元は幅だけ・QR は幅と高さ)。最大文字数を変えると変わる', () {
      final vm = makeViewModel(FakeFiles(), initial: const ReportTemplate());
      addTearDown(vm.dispose);
      vm.addElement(ElementKind.barcode);
      final one = vm.selected!;
      final size = BarcodeLayout.naturalSize(one);
      expect(one.w, closeTo(size.w, 0.01));
      expect(one.h, 20, reason: '高さは指定のまま');
      vm.updateSelected((e) => e.copyWith(maxLength: 40));
      expect(vm.selected!.w, greaterThan(one.w));
      vm.updateSelected((e) => e.copyWith(barcodeType: 'qrCode', maxLength: 30));
      final qr = vm.selected!;
      expect(qr.h, greaterThan(qr.w), reason: '文字の高さを足す');
      expect(qr.w, closeTo(BarcodeLayout.naturalSize(qr).w, 0.01));
      expect(DesignerViewModel.widthLocked(qr), isTrue);
      expect(DesignerViewModel.heightLocked(qr), isTrue);
      // 箱に合わせると、大きさを自由に変えられる
      vm.updateSelected((e) => e.copyWith(barcodeFit: true, w: 55, h: 33));
      expect(vm.selected!.w, 55);
      expect(vm.selected!.h, 33);
      expect(DesignerViewModel.widthLocked(vm.selected!), isFalse);
    });

    test('固定の大きさのバーコードは、ドラッグで大きさを変えても、計算の大きさに戻る', () {
      final vm = makeViewModel(FakeFiles(), initial: const ReportTemplate());
      addTearDown(vm.dispose);
      vm.addElement(ElementKind.barcode);
      final w = vm.selected!.w;
      vm.beginGesture('e1');
      vm.dragResize(30, 6);
      vm.endGesture();
      expect(vm.selected!.w, w, reason: '幅は固定');
      expect(vm.selected!.h, 26, reason: '1 次元の高さは変えられる');
    });
  });

  group('画面', () {
    Future<DesignerViewModel> pump(WidgetTester tester) async {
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
      return vm;
    }

    testWidgets('複数選択では、共通の項目だけ編集でき、種類ごとの項目は読み取り専用(基準の値を表示)', (tester) async {
      final vm = await pump(tester);
      vm.select('e2'); // ラベル
      vm.select('e3', additive: true); // 値
      await tester.pump();
      expect(find.text('2 個を選択中(基準: e2)'), findsOneWidget);
      final key = find.widgetWithText(TextField, 'ラベルのキー');
      expect(key, findsOneWidget);
      expect(tester.widget<TextField>(key).readOnly, isTrue);
      final x = find.widgetWithText(TextField, 'X (mm)');
      expect(tester.widget<TextField>(x).readOnly, isFalse);
      // 共通の項目は、選んだ全部に掛かる
      await tester.enterText(x, '33');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(vm.template.elementById('e2')!.x, 33);
      expect(vm.template.elementById('e3')!.x, 33);
    });

    testWidgets('整列のボタンは、2 つ以上を選んだときだけ押せる。押すと基準に合わせる', (tester) async {
      final vm = await pump(tester);
      final left = find.descendant(
        of: find.byKey(const ValueKey('arrange-left')),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(left).onPressed, isNull);
      vm.select('e2');
      vm.select('e3', additive: true);
      await tester.pump();
      expect(tester.widget<IconButton>(left).onPressed, isNotNull);
      await tester.tap(left);
      await tester.pump();
      expect(vm.template.elementById('e3')!.x, vm.template.elementById('e2')!.x);
    });

    testWidgets('Ctrl + クリックで、重なり順の一覧から複数選択できる', (tester) async {
      final vm = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('layer-e2')));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(find.byKey(const ValueKey('layer-e4')));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(vm.selectedIds, ['e2', 'e4']);
    });

    testWidgets('バーコード: 種類・最大文字数を変えると、大きさが読み取り専用のまま計算で変わる', (tester) async {
      final vm = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('add-barcode')));
      await tester.pump();
      expect(vm.selected!.kind, ElementKind.barcode);
      expect(find.text('バーコードの種類'), findsWidgets);
      final w = find.widgetWithText(TextField, '幅 (mm)');
      expect(tester.widget<TextField>(w).readOnly, isTrue, reason: '固定のバーコードの幅は計算で決まる');
      final before = vm.selected!.w;
      await tester.enterText(find.widgetWithText(TextField, '最大文字数'), '40');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(vm.selected!.maxLength, 40);
      expect(vm.selected!.w, greaterThan(before));
      // 箱に合わせると、幅を入力できる
      await tester.tap(find.byType(Switch).last);
      await tester.pump();
      expect(vm.selected!.barcodeFit, isTrue);
      expect(tester.widget<TextField>(find.widgetWithText(TextField, '幅 (mm)')).readOnly, isFalse);
      expect(find.byType(NumberField), findsWidgets);
    });
  });
}
