// 台帳(実体の一覧)の帳票: 同梱の標準の組み立て・データの提供元・取得元(MasterReportSource)の流れ。
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report/src/entity/entity_report.dart';
import 'package:localized_values/localized_values.dart';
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
}
