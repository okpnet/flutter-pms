// データのキー(画面が渡す変数名): 「利用できるキー」の取り込み・キーから選んで割り当て・検査。
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_designer/src/app/designer_labels.dart';
import 'package:report_designer/report_designer.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

import 'support/fakes.dart';

const _keys = DataKeyCatalog(
  keys: [
    DataKey(path: 'supplier', label: '発注先'),
    DataKey(path: 'amount', label: '発注金額', kind: DataKeyKind.number),
    DataKey(
      path: 'purdetail',
      label: '発注明細',
      kind: DataKeyKind.list,
      children: [
        DataKey(path: 'item', label: '品目'),
        DataKey(path: 'quantity', label: '数量', kind: DataKeyKind.number),
      ],
    ),
  ],
  sampleData: {
    'supplier': 'ABC 商事',
    'amount': '12000',
    'purdetail': [
      {'item': '部品 1', 'quantity': '1'},
    ],
  },
);

void main() {
  late FakeFiles files;
  late DesignerViewModel vm;

  setUp(() {
    files = FakeFiles()..texts['C:/work/keys.json'] = jsonEncode(_keys.toJson());
    vm = makeViewModel(files, initial: const ReportTemplate());
  });
  tearDown(() => vm.dispose());

  test('「利用できるキー」を取り込むと、キーと確認用のデータが入る(1 件の Undo)。外すと自由に書ける状態へ戻る', () async {
    files.nextOpen = 'C:/work/keys.json';
    await vm.importDataKeys();
    expect(vm.notice, DesignerNotice.keysImported);
    expect(vm.noticeDetail, '3');
    expect(vm.dataKeys.map((k) => k.path), ['supplier', 'amount', 'purdetail']);
    expect(vm.template.sampleData['supplier'], 'ABC 商事');
    expect(vm.dataText, contains('ABC 商事'));
    expect(vm.actClearKeys.canExecute, isTrue);
    vm.clearDataKeys();
    expect(vm.dataKeys, isEmpty);
    vm.undo();
    expect(vm.dataKeys, hasLength(3), reason: '外したのを Undo で戻せる');
    vm.undo();
    expect(vm.dataKeys, isEmpty, reason: '取り込みも 1 件の Undo');
    expect(vm.template.sampleData, isEmpty);
  });

  test('キーとして読めないファイルは取り込まず、通知する(キーが空のファイルも)', () async {
    files.texts['C:/work/bad.json'] = '{"dataKeys": []}';
    files.nextOpen = 'C:/work/bad.json';
    await vm.importDataKeys();
    expect(vm.notice, DesignerNotice.invalidFile);
    expect(vm.dataKeys, isEmpty);
    files.texts['C:/work/bad2.json'] = '[1, 2]';
    files.nextOpen = 'C:/work/bad2.json';
    await vm.importDataKeys();
    expect(vm.notice, DesignerNotice.invalidFile);
  });

  test('キーを取り込んだあと、一覧に無いパスは検査が知らせる。キーは帳票のファイルに保存され、開き直しても残る', () async {
    files.nextOpen = 'C:/work/keys.json';
    await vm.importDataKeys();
    vm.addElement(ElementKind.field);
    vm.update('e1', (e) => e.copyWith(binding: 'suplier'));
    expect(
      vm.problems.where((p) => p.kind == ReportProblemKind.unknownKey).map((p) => p.detail),
      ['suplier'],
    );
    vm.update('e1', (e) => e.copyWith(binding: 'supplier'));
    expect(vm.problems.where((p) => p.kind == ReportProblemKind.unknownKey), isEmpty);
    await vm.saveAs();
    final saved = ReportTemplate.fromJson(jsonDecode(files.texts['C:/work/report.json']!) as Map<String, Object?>);
    expect(saved.dataKeys.map((k) => k.path), ['supplier', 'amount', 'purdetail']);
    expect(saved.dataKeys.last.children.map((k) => k.path), ['item', 'quantity']);
  });

  testWidgets('値・表の行・表の列を、キーから選んで割り当てられる(キーが無いときは、選ぶボタンが出ない)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1700, 1000);
    addTearDown(tester.view.reset);
    late DesignerViewModel v;
    final f = FakeFiles()..texts['C:/work/keys.json'] = jsonEncode(_keys.toJson());
    await tester.pumpWidget(
      ReportDesignerApp(
        labels: designerLabels(),
        viewModel: () => v = makeViewModel(f, initial: const ReportTemplate()),
      ),
    );
    await tester.pump();
    v.addElement(ElementKind.field);
    await tester.pump();
    expect(find.byKey(const ValueKey('pickKey')), findsNothing, reason: 'キーが無いときは出ない');
    f.nextOpen = 'C:/work/keys.json';
    await v.importDataKeys();
    await tester.pump();
    // 値のパス
    expect(find.byKey(const ValueKey('pickKey')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pickKey')));
    await tester.pumpAndSettle();
    expect(find.text('発注金額 (amount)'), findsOneWidget);
    expect(find.text('発注明細 (purdetail)'), findsNothing, reason: '配列は値のパスに出ない');
    await tester.tap(find.text('発注先 (supplier)'));
    await tester.pumpAndSettle();
    expect(v.selected!.binding, 'supplier');
    // 表: 行は配列のキーから、列は選んだ配列の子のキーから
    v.addElement(ElementKind.table);
    await tester.pump();
    final pickers = find.byKey(const ValueKey('pickKey'));
    await tester.tap(pickers.first);
    await tester.pumpAndSettle();
    expect(find.text('発注先 (supplier)'), findsNothing, reason: '行には配列だけ');
    await tester.tap(find.text('発注明細 (purdetail)'));
    await tester.pumpAndSettle();
    expect(v.selected!.rowsBinding, 'purdetail');
    await tester.tap(find.byKey(const ValueKey('pickKey')).at(1));
    await tester.pumpAndSettle();
    expect(find.text('品目 (item)'), findsOneWidget);
    await tester.tap(find.text('数量 (quantity)'));
    await tester.pumpAndSettle();
    expect(v.selected!.columns.first.field, 'quantity');
    // 割り当てた列は一覧にある。割り当てていない既定の列(amount)は、一覧に無いので知らせる
    expect(
      v.problems.where((p) => p.kind == ReportProblemKind.unknownKey).map((p) => p.detail),
      isNot(contains('purdetail.quantity')),
    );
    expect(
      v.problems.where((p) => p.kind == ReportProblemKind.unknownKey).map((p) => p.detail),
      contains('purdetail.amount'),
    );
  });
}
