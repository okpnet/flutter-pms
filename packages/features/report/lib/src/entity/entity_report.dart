import 'dart:convert';

import 'package:feature_shared/feature_shared.dart' show EntityReportColumn, EntityReportRequest;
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

/// 台帳の帳票のデータの提供元。
///
/// リストレポートは、行を 1 行ずつ流す(JSON Lines。大容量でも、表の行をまとめて持たない)。
/// レコードレポートは、選んだ 1 件の項目を共通値にし、子は共通値の中の配列(キーは子の実体のキー)にする。
class EntityReportDataProvider implements IReportDataProvider, IReportDataCatalogProvider {
  EntityReportDataProvider(this.request, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final EntityReportRequest request;
  final DateTime Function() _clock;

  @override
  Future<DataKeyCatalog> catalog(ReportDataRequest request) => buildCatalog();

  @override
  Future<ReportInput> input(ReportDataRequest request) async {
    final rows = await this.request.loadRows();
    final now = _clock();
    String two(int v) => v.toString().padLeft(2, '0');
    final common = <String, Object?>{
      'title': this.request.title,
      'issuedAt': '${now.year}/${two(now.month)}/${two(now.day)}',
    };
    if (this.request.record) {
      if (rows.isNotEmpty) common.addAll(rows.first);
      for (final child in this.request.children) {
        common[child.key] = await child.loadRows();
      }
      return ReportInput(common: common);
    }
    return ReportInput(
      common: common,
      // 1 行 = 1 件の JSON。行の終わりの改行で区切る
      jsonLines: Stream.fromIterable([for (final r in rows) '${jsonEncode(r)}\n']),
    );
  }
}

DataKey _key(EntityReportColumn c) => DataKey(
  path: c.key,
  label: c.label,
  kind: c.numeric ? DataKeyKind.number : DataKeyKind.text,
);

/// 台帳の帳票の**データのキー**(帳票を作る人が選ぶ変数名)と確認用のデータ。
///
/// リストレポート: `title`・`issuedAt` と、行の配列 `rows`(子のキー = 台帳の列)。ストリームの行は、データ部の表に流れる。
/// レコードレポート: `title`・`issuedAt`・選んだ 1 件の項目のキー、子の実体ごとの配列(キー = 子の実体のキー、子のキー = 子の列)。
/// 確認用のデータは、先頭の数行(帳票作成アプリのプレビュー用)。
extension EntityReportCatalog on EntityReportDataProvider {
  Future<DataKeyCatalog> buildCatalog() async {
    const sampleRows = 3;
    final rows = await request.loadRows();
    final sample = <String, Object?>{'title': request.title, 'issuedAt': '2026/12/01'};
    final keys = <DataKey>[
      const DataKey(path: 'title', label: '題名'),
      const DataKey(path: 'issuedAt', label: '日付'),
    ];
    if (request.record) {
      keys.addAll([for (final c in request.columns) _key(c)]);
      if (rows.isNotEmpty) sample.addAll(rows.first);
      for (final child in request.children) {
        keys.add(DataKey(path: child.key, label: child.title, kind: DataKeyKind.list, children: [for (final c in child.columns) _key(c)]));
        sample[child.key] = (await child.loadRows()).take(sampleRows).toList();
      }
    } else {
      keys.add(DataKey(path: 'rows', label: request.title, kind: DataKeyKind.list, children: [for (final c in request.columns) _key(c)]));
      sample['rows'] = rows.take(sampleRows).toList();
    }
    return DataKeyCatalog(keys: keys, sampleData: sample);
  }
}

/// レコードレポート(1 件を出す帳票)の同梱の標準。A4 縦・見出し(題名・日付)・項目(2 列。複数行は 1 行を使う)・
/// 子の表(所有する子の台帳・明細。残りの高さを等分)・ページ番号。
ReportTemplate entityRecordReportTemplate(EntityReportRequest request) {
  const page = PageSetup();
  const margin = 10.0;
  final width = page.widthMm - margin * 2;
  final height = page.heightMm - margin * 2;
  const headerHeight = 22.0;
  const footerHeight = 10.0;
  const rowH = 8.0;
  const labelW = 30.0;
  final colW = width / 2;
  final fieldW = colW - labelW - 2;
  final elements = <ReportElement>[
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
  ];
  final labels = <String, LocalizedValues>{};
  // 項目: 2 列に並べる。複数に見える長い項目(備考など)は、後ろにまとめて 1 行を使う
  var y = margin + headerHeight + 2;
  var col = 0;
  var n = 0;
  for (final c in request.columns) {
    labels['f.${c.key}'] = LocalizedValues({'ja': c.label});
    final x = margin + col * colW;
    elements.add(
      ReportElement(
        id: 'l$n',
        kind: ElementKind.label,
        labelKey: 'f.${c.key}',
        x: x,
        y: y,
        w: labelW,
        h: rowH,
        bold: true,
      ),
    );
    elements.add(
      ReportElement(
        id: 'v$n',
        kind: ElementKind.field,
        binding: c.key,
        x: x + labelW,
        y: y,
        w: fieldW,
        h: rowH,
        align: c.numeric ? TextAlignment.right : TextAlignment.left,
        borderWidth: 0.2,
      ),
    );
    n++;
    col++;
    if (col == 2) {
      col = 0;
      y += rowH + 1;
    }
  }
  if (col != 0) y += rowH + 1;
  // 子の表: 残りの高さを等分する
  final bottom = margin + height - footerHeight - 2;
  final children = request.children;
  if (children.isNotEmpty) {
    y += 3;
    final each = (bottom - y) / children.length;
    for (final child in children) {
      labels['c.${child.key}'] = LocalizedValues({'ja': child.title});
      elements.add(
        ReportElement(
          id: 'ct_${child.key}',
          kind: ElementKind.label,
          labelKey: 'c.${child.key}',
          x: margin,
          y: y,
          w: width,
          h: rowH,
          bold: true,
        ),
      );
      final colWidth = child.columns.isEmpty ? width : width / child.columns.length;
      for (final c in child.columns) {
        labels['c.${child.key}.${c.key}'] = LocalizedValues({'ja': c.label});
      }
      elements.add(
        ReportElement(
          id: 'tb_${child.key}',
          kind: ElementKind.table,
          rowsBinding: child.key,
          x: margin,
          y: y + rowH,
          w: width,
          h: each - rowH,
          rowHeight: 7,
          columns: [
            for (final c in child.columns)
              TableColumn(
                labelKey: 'c.${child.key}.${c.key}',
                field: c.key,
                widthMm: colWidth,
                align: c.numeric ? TextAlignment.right : TextAlignment.left,
              ),
          ],
        ),
      );
      y += each;
    }
  }
  return ReportTemplate(
    name: 'record${request.accessPath.replaceAll('/', '_')}',
    page: page,
    headerHeightMm: headerHeight,
    footerHeightMm: footerHeight,
    elements: elements,
    labels: LabelCatalog(labels),
  );
}

/// 台帳の帳票の、同梱の標準の定義(画面の名前 = 台帳の題名)。リストレポートは一覧、レコードレポートは 1 件。
BundledReportDefinition entityBundledReport(EntityReportRequest request) =>
    request.record
    ? BundledReportDefinition(
        id: 'record',
        name: LocalizedValues({'ja': '${request.title}(1 件)', 'en': '${request.title} (record)'}),
        template: entityRecordReportTemplate(request),
      )
    : BundledReportDefinition(
        id: 'list',
        name: LocalizedValues({'ja': '${request.title}一覧', 'en': '${request.title} list'}),
        template: entityListReportTemplate(request),
      );
