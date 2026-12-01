// 台帳(実体の一覧)の帳票: 同梱の標準の組み立て・データの提供元・取得元(MasterReportSource)の流れ。
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report/src/entity/entity_report.dart';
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
}
