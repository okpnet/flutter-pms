import 'dart:convert';

import 'package:feature_shared/feature_shared.dart' show EntityReportRequest;
import 'package:localized_values/localized_values.dart';
import 'package:report_template/report_template.dart';

import '../../report_api.dart';
import '../master/report_master.dart';

/// 台帳(実体の一覧)の同梱の標準の帳票。A4 横・見出し(題名・日付)・表・ページ番号。
///
/// 列は、台帳が画面に出している項目([EntityReportRequest.columns])。幅は、表の幅を列の数で等分する。
/// 数値の列は右寄せ。固定ラベルは日本語(基準)。DB のレポートマスタに標準がある画面は、そちらが使われる。
ReportTemplate entityListReportTemplate(EntityReportRequest request) {
  const page = PageSetup(landscape: true);
  const margin = 10.0;
  final width = page.widthMm - margin * 2;
  final height = page.heightMm - margin * 2;
  const headerHeight = 22.0;
  const footerHeight = 10.0;
  final columns = request.columns;
  final columnWidth = columns.isEmpty ? width : width / columns.length;
  return ReportTemplate(
    name: 'entity${request.accessPath.replaceAll('/', '_')}',
    page: page,
    headerHeightMm: headerHeight,
    footerHeightMm: footerHeight,
    elements: [
      ReportElement(
        id: 'title',
        section: ReportSection.header,
        kind: ElementKind.field,
        binding: 'title',
        x: margin,
        y: margin + 2,
        w: width * 0.7,
        h: 10,
        fontSize: 16,
        bold: true,
      ),
      ReportElement(
        id: 'issued',
        section: ReportSection.header,
        kind: ElementKind.field,
        binding: 'issuedAt',
        x: margin + width * 0.7,
        y: margin + 2,
        w: width * 0.3,
        h: 10,
        align: TextAlignment.right,
      ),
      ReportElement(
        id: 'table',
        kind: ElementKind.table,
        rowsBinding: 'rows', // データ部の表は、ストリームの行を受ける(パスは検査のため)
        x: margin,
        y: margin + headerHeight,
        w: width,
        h: height - headerHeight - footerHeight,
        rowHeight: 7,
        columns: [
          for (final c in columns)
            TableColumn(
              labelKey: 'col.${c.key}',
              field: c.key,
              widthMm: columnWidth,
              align: c.numeric ? TextAlignment.right : TextAlignment.left,
            ),
        ],
      ),
      ReportElement(
        id: 'pages',
        section: ReportSection.footer,
        kind: ElementKind.text,
        text: '{page} / {pages}',
        x: margin + width / 2 - 15,
        y: margin + height - footerHeight + 1,
        w: 30,
        h: 8,
        align: TextAlignment.center,
      ),
    ],
    labels: LabelCatalog({
      for (final c in columns) 'col.${c.key}': LocalizedValues({'ja': c.label}),
    }),
  );
}

/// 台帳の帳票のデータの提供元。行は、1 行ずつ流す(JSON Lines。大容量でも、表の行をまとめて持たない)。
class EntityReportDataProvider implements IReportDataProvider {
  EntityReportDataProvider(this.request, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final EntityReportRequest request;
  final DateTime Function() _clock;

  @override
  Future<ReportInput> input(ReportDataRequest request) async {
    final rows = await this.request.loadRows();
    final now = _clock();
    String two(int v) => v.toString().padLeft(2, '0');
    return ReportInput(
      common: {
        'title': this.request.title,
        'issuedAt': '${now.year}/${two(now.month)}/${two(now.day)}',
      },
      // 1 行 = 1 件の JSON。行の終わりの改行で区切る
      jsonLines: Stream.fromIterable([for (final r in rows) '${jsonEncode(r)}\n']),
    );
  }
}

/// 台帳の帳票の、同梱の標準の定義(画面の名前 = 台帳の題名)。
BundledReportDefinition entityBundledReport(EntityReportRequest request) =>
    BundledReportDefinition(
      id: 'list',
      name: LocalizedValues({'ja': '${request.title}一覧', 'en': '${request.title} list'}),
      template: entityListReportTemplate(request),
    );
