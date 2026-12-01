import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report_designer/src/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

import 'support/fakes.dart';

void main() {
  late FakeFiles files;
  late DesignerViewModel vm;

  setUp(() {
    files = FakeFiles();
    vm = makeViewModel(files, initial: const ReportTemplate());
  });
  tearDown(() => vm.dispose());

  group('要素の編集と Undo/Redo', () {
    test('要素を足すと選択され、id は重ならない。Undo で消え、Redo で戻る', () {
      vm.addElement(ElementKind.label);
      vm.addElement(ElementKind.table);
      expect(vm.template.elements.map((e) => e.id), ['e1', 'e2']);
      expect(vm.selectedId, 'e2');
      expect(vm.selected!.columns, hasLength(2));
      expect(vm.dirty, isTrue);
      vm.undo();
      expect(vm.template.elements.map((e) => e.id), ['e1']);
      expect(vm.selectedId, isNull, reason: '消えた要素の選択は外れる');
      expect(vm.canRedo, isTrue);
      vm.redo();
      expect(vm.template.elements, hasLength(2));
    });

    test('update・複製・前面/背面・削除', () {
      vm.addElement(ElementKind.text);
      vm.update('e1', (e) => e.copyWith(text: '見出し', fontSize: 14));
      expect(vm.template.elementById('e1')!.text, '見出し');
      vm.duplicateSelected();
      expect(vm.template.elements.map((e) => e.id), ['e1', 'e2']);
      expect(vm.selected!.x, vm.template.elementById('e1')!.x + 5);
      vm.select('e1');
      vm.reorderSelected(toFront: true);
      expect(vm.template.elements.map((e) => e.id), ['e2', 'e1']);
      vm.reorderSelected(toFront: false);
      expect(vm.template.elements.map((e) => e.id), ['e1', 'e2']);
      vm.deleteSelected();
      expect(vm.template.elements.map((e) => e.id), ['e2']);
    });

    test('ドラッグは、終わったときに 1 件だけ Undo に積む。位置は mm の単位に丸める', () {
      vm.addElement(ElementKind.rect);
      final start = vm.selected!;
      vm.beginGesture('e1');
      vm.dragMove(2.4, 0.4);
      vm.dragMove(10.2, 5.6);
      expect(vm.selected!.x, start.x + 10);
      expect(vm.selected!.y, start.y + 6);
      vm.endGesture();
      vm.beginGesture('e1');
      vm.dragResize(5.4, 5.4);
      vm.endGesture();
      expect(vm.selected!.w, start.w + 5);
      vm.undo(); // 大きさ
      expect(vm.selected!.w, start.w);
      expect(vm.selected!.x, start.x + 10, reason: '移動は 1 件');
      vm.undo(); // 移動
      expect(vm.selected!.x, start.x);
      vm.undo(); // 追加
      expect(vm.template.elements, isEmpty);
    });

    test('用紙と名前の変更で、検査が更新される(余白をはみ出す要素)', () {
      vm.addElement(ElementKind.rect); // x = 余白(10) から
      expect(vm.problems.where((p) => p.kind == ReportProblemKind.outOfPrintArea), isEmpty);
      vm.setPage(vm.template.page.copyWith(marginMm: 50));
      expect(vm.problems.any((p) => p.kind == ReportProblemKind.outOfPrintArea), isTrue);
      vm.setName('請求書');
      expect(vm.template.name, '請求書');
    });
  });

  group('固定ラベル', () {
    test('ラベルのキーを設定すると、一覧に空の値で足される。翻訳の漏れが検査に出る', () {
      vm.addElement(ElementKind.label);
      vm.setLabelKey('e1', 'doc.title');
      expect(vm.template.labelCatalog.contains('doc.title'), isTrue);
      vm.setLabel('doc.title', 'ja', '請求書');
      vm.setLabel('doc.other', 'en', 'Other');
      expect(vm.template.labelCatalog.resolve('doc.title', 'ja'), '請求書');
      expect(
        vm.problems.any((p) => p.kind == ReportProblemKind.untranslatedLabel && p.detail == 'doc.title:en'),
        isTrue,
      );
      vm.setLabel('doc.title', 'en', 'Invoice');
      vm.setPreviewLanguage('en');
      expect(vm.resolver.label('doc.title'), 'Invoice');
    });

    test('キーの名前を変えると、使っている要素と表の列も直る。言語を足せる', () {
      vm.addElement(ElementKind.table);
      vm.update('e1', (e) => e.copyWith(columns: [const TableColumn(labelKey: 'a', field: 'x')]));
      vm.addLabelKey('a');
      expect(vm.addLabelKey('a'), isFalse, reason: '既にあるキー');
      vm.renameLabelKey('a', 'b');
      expect(vm.template.labelCatalog.contains('b'), isTrue);
      expect(vm.template.elementById('e1')!.columns.single.labelKey, 'b');
      vm.addLanguage('FR');
      expect(vm.languages, contains('fr'));
    });

    test('外から注入したラベルで上書きして取り込める', () {
      vm.addLabelKey('k');
      vm.setLabel('k', 'ja', '元');
      vm.importLabelCatalog(LabelCatalog.fromJson({
        'labels': {'k': {'ja': '注入'}},
      }));
      expect(vm.template.labelCatalog.resolve('k', 'ja'), '注入');
      expect(vm.notice, DesignerNotice.labelsImported);
    });
  });

  group('確認用のデータ', () {
    test('JSON として読めないときは、定義を変えずに誤りを示す', () {
      vm.setSampleDataText('{"a": 1}');
      expect(vm.template.sampleData, {'a': 1});
      vm.setSampleDataText('{壊れ');
      expect(vm.dataInvalid, isTrue);
      expect(vm.template.sampleData, {'a': 1});
      vm.setSampleDataText('[1]');
      expect(vm.dataInvalid, isTrue, reason: 'オブジェクトでない');
      vm.setSampleDataText('{"b": 2}');
      expect(vm.dataInvalid, isFalse);
      vm.undo();
      expect(vm.dataText, contains('"a"'), reason: 'Undo で入力欄も戻る');
    });
  });

  group('ファイルと PDF', () {
    test('名前を付けて保存 → 上書き保存 → 開く(往復)。保存で未保存の印が消える', () async {
      vm.addElement(ElementKind.text);
      vm.setName('請求書');
      expect(vm.dirty, isTrue);
      await vm.save(); // パスが無いので「名前を付けて保存」
      expect(vm.filePath, 'C:/work/report.json');
      expect(vm.dirty, isFalse);
      expect(vm.notice, DesignerNotice.saved);
      vm.update('e1', (e) => e.copyWith(text: '変更'));
      await vm.save(); // 上書き(ダイアログなし)
      final saved = ReportTemplate.fromJson(
        jsonDecode(files.texts['C:/work/report.json']!) as Map<String, Object?>,
      );
      expect(saved.elementById('e1')!.text, '変更');

      final other = makeViewModel(files, initial: const ReportTemplate());
      addTearDown(other.dispose);
      files.nextOpen = 'C:/work/report.json';
      await other.open();
      expect(other.template.name, '請求書');
      expect(other.notice, DesignerNotice.opened);
      expect(other.canUndo, isFalse, reason: '開いたら履歴は空');
      expect(other.dirty, isFalse);
    });

    test('取り消し・読めないファイル・読めないときの通知', () async {
      files.nextSave = null;
      await vm.saveAs();
      expect(vm.notice, isNull, reason: '取り消しは何もしない');
      files.nextOpen = 'C:/none.json';
      await vm.open();
      expect(vm.notice, DesignerNotice.openFailed);
      files.texts['C:/bad.json'] = '[1,2]';
      files.nextOpen = 'C:/bad.json';
      await vm.open();
      expect(vm.notice, DesignerNotice.invalidFile);
      files.texts['C:/bad2.json'] = '壊れた';
      files.nextOpen = 'C:/bad2.json';
      await vm.open();
      expect(vm.notice, DesignerNotice.invalidFile);
    });

    test('PDF を書き出し、既定のアプリで開く。表示の言語とデータが反映される', () async {
      final v = makeViewModel(files); // 見本
      addTearDown(v.dispose);
      v.setPreviewLanguage('en');
      await v.exportPdf();
      expect(v.notice, DesignerNotice.exported);
      expect(String.fromCharCodes(files.bytes['C:/work/report.pdf']!.take(5)), '%PDF-');
      expect(files.opened, ['C:/work/report.pdf']);
    });

    test('フォントが読めないときは、失敗を通知する(落ちない)', () async {
      final v = makeViewModel(files, fonts: () async => throw StateError('no font'));
      addTearDown(v.dispose);
      await v.exportPdf();
      expect(v.notice, DesignerNotice.exportFailed);
      expect(files.opened, isEmpty);
    });

    test('見本・新規で、履歴と選択がリセットされる', () {
      vm.addElement(ElementKind.text);
      vm.newSample();
      expect(vm.template.name, 'sample_invoice');
      expect(vm.canUndo, isFalse);
      expect(vm.dirty, isFalse);
      expect(vm.dataText, contains('customer'));
      vm.newBlank();
      expect(vm.template.elements, isEmpty);
    });
  });
}
