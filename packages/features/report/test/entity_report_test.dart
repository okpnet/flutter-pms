// 台帳(実体の一覧)の帳票: 同梱の標準の組み立て・データの提供元・取得元(MasterReportSource)の流れ。
import 'dart:convert';
import 'dart:typed_data';

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report/src/entity/entity_report.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';

EntityReportRequest _request(int rows) => EntityReportRequest(
  accessPath: '/e/unit',
  title: '単位',
  columns: const [
    EntityReportColumn(key: 'code', label: 'コード'),
    EntityReportColumn(key: 'name', label: '名称'),
    EntityReportColumn(key: 'ratio', label: '係数', numeric: true),
  ],
  loadRows: () async => [
    for (var i = 1; i <= rows; i++)
      {'code': 'U-$i', 'name': '単位 $i', 'ratio': '$i'},
  ],
);

void main() {
  test('同梱の標準は、A4 横・列の数だけの表・見出し・ページ番号で、検査に通る', () {
    final t = entityListReportTemplate(_request(1));
    expect(t.page.landscape, isTrue);
    expect(t.dataTable?.columns.map((c) => c.field), ['code', 'name', 'ratio']);
    expect(t.dataTable?.columns.last.align, TextAlignment.right);
    expect(const ReportValidator().validate(t, checkSampleData: false), isEmpty);
  });

  test('台帳の行が、表に流れてページに分かれる(1 行ずつ流す)', () async {
    final request = _request(60);
    final source = MasterReportSource(
      accessPath: '/e/unit',
      gateway: InMemoryReportMasterGateway(),
      bundled: entityBundledReport(request),
      inputBuilder: (template, params) => EntityReportDataProvider(request).input(
        ReportDataRequest(accessPath: '/e/unit', template: template, params: params),
      ),
    );
    final list = await source.list();
    expect(list.single.isStandard, isTrue);
    expect(list.single.isBundled, isTrue);
    final bundle = await source.load(list.single.id);
    final resolver = await ReportResolver.fromInput(bundle.template, bundle.input);
    expect(resolver.pageCount, greaterThan(1));
    var rows = 0;
    for (var p = 1; p <= resolver.pageCount; p++) {
      rows += resolver.rowsOnPage(bundle.template.dataTable!, p).length;
    }
    expect(rows, 60);
  });

  group('レコードレポート(1 件 + 子の表)', () {
    EntityReportRequest record() => EntityReportRequest(
      accessPath: '/e/purchase',
      title: '発注',
      record: true,
      columns: const [
        EntityReportColumn(key: 'supplier', label: '発注先'),
        EntityReportColumn(key: 'amount', label: '発注金額', numeric: true),
        EntityReportColumn(key: 'remarks', label: '備考'),
      ],
      loadRows: () async => [
        {'supplier': 'ABC 商事', 'amount': '12000', 'remarks': '至急'},
      ],
      children: [
        EntityReportChild(
          key: 'purdetail',
          title: '発注明細',
          columns: const [
            EntityReportColumn(key: 'item', label: '品目'),
            EntityReportColumn(key: 'quantity', label: '数量', numeric: true),
          ],
          loadRows: () async => [
            for (var i = 1; i <= 3; i++) {'item': '部品 $i', 'quantity': '$i'},
          ],
        ),
      ],
    );

    test('同梱の標準は、A4 縦・項目の見出しと値・子の表(共通値の中の配列)で、検査に通る', () {
      final t = entityRecordReportTemplate(record());
      expect(t.page.landscape, isFalse);
      final tables = t.elements.where((e) => e.kind == ElementKind.table).toList();
      expect(tables.single.rowsBinding, 'purdetail');
      expect(tables.single.columns.map((c) => c.field), ['item', 'quantity']);
      expect(t.elements.where((e) => e.kind == ElementKind.field && e.binding == 'supplier'), hasLength(1));
      expect(const ReportValidator().validate(t, checkSampleData: false), isEmpty);
      expect(entityBundledReport(record()).id, 'record');
    });

    test('1 件の項目と子の行が共通値に入り、子の行が表に出る', () async {
      final request = record();
      final input = await EntityReportDataProvider(request).input(
        ReportDataRequest(
          accessPath: '/e/purchase',
          template: entityRecordReportTemplate(request),
          record: true,
        ),
      );
      expect(input.common['supplier'], 'ABC 商事');
      expect((input.common['purdetail'] as List), hasLength(3));
      final template = entityRecordReportTemplate(request);
      final resolver = await ReportResolver.fromInput(template, input);
      expect(resolver.pageCount, 1);
      final table = template.elements.firstWhere((e) => e.kind == ElementKind.table);
      expect(resolver.rowsOnPage(table, 1).map((r) => r.first), ['部品 1', '部品 2', '部品 3']);
    });

    test('取得元は、種類(リスト・レコード)ごとに、DB のレポートを分ける。標準も種類ごと', () async {
      ReportMasterEntry entry(String id, {required bool isRecord, required bool isDefault}) => ReportMasterEntry(
        id: id,
        code: id,
        name: LocalizedValues({'ja': id}),
        isDefault: isDefault,
        isRecord: isRecord,
        accessPath: '/e/purchase',
      );
      final gateway = InMemoryReportMasterGateway(
        entries: [
          entry('L1', isRecord: false, isDefault: true),
          entry('R1', isRecord: true, isDefault: true),
          entry('R2', isRecord: true, isDefault: false),
        ],
      );
      final list = await MasterReportSource(accessPath: '/e/purchase', gateway: gateway).list();
      expect(list.map((e) => e.id), ['db:L1']);
      final recordList = await MasterReportSource(accessPath: '/e/purchase', gateway: gateway, record: true).list();
      expect(recordList.map((e) => e.id), ['db:R1', 'db:R2']);
      expect(recordList.first.isStandard, isTrue);
    });
  });

  group('データのキー(画面が渡す変数名)', () {
    EntityReportRequest listRequest() => _request(10);

    EntityReportRequest recordRequest() => EntityReportRequest(
      accessPath: '/e/purchase',
      title: '発注',
      record: true,
      columns: const [
        EntityReportColumn(key: 'supplier', label: '発注先'),
        EntityReportColumn(key: 'amount', label: '発注金額', numeric: true),
      ],
      loadRows: () async => [
        {'supplier': 'ABC 商事', 'amount': '12000'},
      ],
      children: [
        EntityReportChild(
          key: 'purdetail',
          title: '発注明細',
          columns: const [
            EntityReportColumn(key: 'item', label: '品目'),
            EntityReportColumn(key: 'quantity', label: '数量', numeric: true),
          ],
          loadRows: () async => [
            for (var i = 1; i <= 5; i++) {'item': '部品 $i', 'quantity': '$i'},
          ],
        ),
      ],
    );

    test('リスト: title・issuedAt と、行の配列 rows(子のキー = 台帳の列)。確認用のデータは先頭の数行', () async {
      final catalog = await EntityReportDataProvider(listRequest()).buildCatalog();
      expect(catalog.keys.map((k) => k.path), ['title', 'issuedAt', 'rows']);
      final rows = catalog.keys.last;
      expect(rows.isList, isTrue);
      expect(rows.children.map((k) => k.path), ['code', 'name', 'ratio']);
      expect(rows.children.last.kind, DataKeyKind.number);
      expect((catalog.sampleData['rows'] as List), hasLength(3));
    });

    test('レコード: 1 件の項目のキー + 子の配列(キー = 子の実体)。確認用のデータは項目と子の先頭の数行', () async {
      final catalog = await EntityReportDataProvider(recordRequest()).buildCatalog();
      expect(catalog.keys.map((k) => k.path), ['title', 'issuedAt', 'supplier', 'amount', 'purdetail']);
      expect(catalog.keys.last.children.map((k) => k.path), ['item', 'quantity']);
      expect(catalog.sampleData['supplier'], 'ABC 商事');
      expect((catalog.sampleData['purdetail'] as List), hasLength(3));
    });

    test('同梱の標準は、自分が教えるキーの中だけを使う(キーを持たせても、検査の unknownKey が出ない)', () async {
      for (final request in [listRequest(), recordRequest()]) {
        final catalog = await EntityReportDataProvider(request).buildCatalog();
        final template = entityBundledReport(request).template.copyWith(
          dataKeys: catalog.keys,
          sampleData: catalog.sampleData,
        );
        final problems = const ReportValidator().validate(template);
        expect(
          problems.where((p) => p.kind == ReportProblemKind.unknownKey || p.kind == ReportProblemKind.unknownPath),
          isEmpty,
          reason: '${request.record ? 'レコード' : 'リスト'}',
        );
      }
    });

    test('取得元の読み込みでキーが付き、画面の「キーを書き出す」が JSON を保存する', () async {
      final request = recordRequest();
      final provider = EntityReportDataProvider(request);
      final source = MasterReportSource(
        accessPath: '/e/purchase',
        gateway: InMemoryReportMasterGateway(),
        bundled: entityBundledReport(request),
        record: true,
        inputBuilder: (t, params) => provider.input(
          ReportDataRequest(accessPath: '/e/purchase', template: t, params: params, record: true),
        ),
        catalogBuilder: (t, params) => provider.catalog(
          ReportDataRequest(accessPath: '/e/purchase', template: t, params: params, record: true),
        ),
      );
      final saver = _CaptureSaver();
      final vm = ReportPrintViewModel(
        source: source,
        saver: saver,
        printer: _NoPrinter(),
        loadFonts: () async => throw UnimplementedError(),
        accessPath: '/e/purchase',
      );
      addTearDown(vm.dispose);
      await vm.reload();
      expect(vm.hasKeys, isTrue);
      await vm.exportKeys();
      expect(vm.notice, ReportNotice.keysExported);
      expect(saver.fileName, startsWith('keys_'));
      expect(saver.fileName, endsWith('.json'));
      final back = DataKeyCatalog.fromJson(jsonDecode(utf8.decode(saver.bytes!)) as Map<String, Object?>);
      expect(back.keys.map((k) => k.path), contains('purdetail'));
      expect(back.sampleData['supplier'], 'ABC 商事');
    });
  });
}

class _CaptureSaver implements IReportPdfSaver {
  String? fileName;
  Uint8List? bytes;

  @override
  Future<String?> save({required String fileName, required Uint8List bytes}) async {
    this.fileName = fileName;
    this.bytes = bytes;
    return 'out/$fileName';
  }
}

class _NoPrinter implements IReportPrinter {
  @override
  Future<List<PrinterInfo>> listPrinters() async => const [];
  @override
  Future<bool> printWithDialog(Uint8List pdf, {String name = 'Document'}) async => true;
  @override
  Future<bool> directPrint(Uint8List pdf, PrinterInfo printer, {String name = 'Document'}) async => true;
}
