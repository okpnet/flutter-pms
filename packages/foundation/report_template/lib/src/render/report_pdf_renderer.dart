import 'dart:typed_data';

import 'package:localized_values/localized_values.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../barcode/barcode_layout.dart';
import '../data/report_input.dart';
import '../model/report_element.dart';
import '../model/report_template.dart';
import 'report_resolver.dart';

/// PDF に埋め込むフォント(TrueType のバイト列)。日本語を出すには、日本語を含むフォントを渡す
/// (`markdown_pdf` の `loadBundledPdfFonts` が読む同梱のフォントを、そのまま渡せる)。
class ReportFonts {
  const ReportFonts({required this.regular, required this.bold});

  final Uint8List regular;
  final Uint8List bold;
}

/// [ReportPdfRenderer.renderResult] の結果。
class ReportRenderResult {
  const ReportRenderResult({
    required this.bytes,
    required this.pageCount,
    this.badLines = const [],
  });

  final Uint8List bytes;
  final int pageCount;

  /// 読めなかった明細の行番号(1 始まり。読み飛ばした)。
  final List<int> badLines;
}

/// 帳票の定義とデータから、PDF(全ページ)を作る。画面を持たない(Flutter に依存しない)。
///
/// 要素の位置は mm で、用紙の左上が原点。全ページに全要素を描き、表だけが行を分けて次のページへ送る。
/// 文字は [ReportResolver] が決める(デザイナーの画面と同じ結果)。
class ReportPdfRenderer {
  const ReportPdfRenderer();

  static const _mm = PdfPageFormat.mm;

  /// PDF を作る。データは、小さいとき [data](共通値の JSON)、大容量の明細は [input](テキストのストリーム)で渡す。
  /// [startPage] は、開始のページ番号(ページ番号の指定はこれだけ)。
  Future<Uint8List> render(
    ReportTemplate template, {
    required ReportFonts fonts,
    Map<String, Object?> data = const {},
    ReportInput? input,
    String language = 'ja',
    LabelCatalog? injectedLabels,
    DateTime? now,
    int startPage = 1,
  }) async => (await renderResult(
    template,
    fonts: fonts,
    data: data,
    input: input,
    language: language,
    injectedLabels: injectedLabels,
    now: now,
    startPage: startPage,
  )).bytes;

  /// [render] と同じで、ページ数・読めなかった明細の行も返す。
  Future<ReportRenderResult> renderResult(
    ReportTemplate template, {
    required ReportFonts fonts,
    Map<String, Object?> data = const {},
    ReportInput? input,
    String language = 'ja',
    LabelCatalog? injectedLabels,
    DateTime? now,
    int startPage = 1,
  }) async {
    final resolver = await ReportResolver.fromInput(
      template,
      input ?? ReportInput(common: data),
      language: language,
      injectedLabels: injectedLabels,
      now: now,
      startPage: startPage,
    );
    return renderResolved(resolver, fonts: fonts);
  }

  /// 決めてある内容([ReportResolver])から PDF を作る(読んだ明細を使い回して、言語・開始番号だけ変えて作り直せる)。
  Future<ReportRenderResult> renderResolved(
    ReportResolver resolver, {
    required ReportFonts fonts,
  }) async {
    final template = resolver.template;
    final doc = pw.Document(
      title: template.name,
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(ByteData.sublistView(fonts.regular)),
        bold: pw.Font.ttf(ByteData.sublistView(fonts.bold)),
      ),
    );
    final format = PdfPageFormat(
      template.page.widthMm * _mm,
      template.page.heightMm * _mm,
    );
    final pages = resolver.pageCount;
    for (var page = 1; page <= pages; page++) {
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.SizedBox(
            width: format.width,
            height: format.height,
            child: pw.Stack(
              children: [
                for (final e in resolver.placedElements(page))
                  _element(e, resolver, page),
              ],
            ),
          ),
        ),
      );
    }
    return ReportRenderResult(
      bytes: await doc.save(),
      pageCount: pages,
      badLines: resolver.badLines,
    );
  }

  pw.Widget _element(ReportElement e, ReportResolver r, int page) {
    switch (e.kind) {
      case ElementKind.text:
      case ElementKind.label:
      case ElementKind.field:
        return _placed(e, _frame(e, _text(r.textOf(e, page: page), e)));
      case ElementKind.rect:
        return _placed(e, _frame(e, null));
      case ElementKind.line:
        final horizontal = e.w >= e.h;
        final t = (e.borderWidth <= 0 ? 0.2 : e.borderWidth) * _mm;
        return pw.Positioned(
          left: e.x * _mm,
          top: e.y * _mm,
          child: pw.Container(
            width: horizontal ? e.w * _mm : t,
            height: horizontal ? t : e.h * _mm,
            color: _color(e.color),
          ),
        );
      case ElementKind.table:
        return _placed(e, _table(e, r, page));
      case ElementKind.barcode:
        return _placed(e, _barcode(e, r.barcodeOf(e, page: page)));
    }
  }

  /// バーコード。黒い部分は [BarcodeLayout] の結果をそのまま四角で描く(画面と同じ位置・大きさ)。
  pw.Widget _barcode(ReportElement e, BarcodeDrawing d) {
    final color = _color(e.color);
    return pw.SizedBox(
      width: e.w * _mm,
      height: e.h * _mm,
      child: pw.Stack(
        children: [
          pw.Positioned.fill(
            child: pw.CustomPaint(
              painter: (canvas, size) {
                canvas.setFillColor(color);
                for (final b in d.bars) {
                  // PDF は左下が原点
                  canvas.drawRect(
                    b.left * _mm,
                    size.y - (b.top + b.height) * _mm,
                    b.width * _mm,
                    b.height * _mm,
                  );
                }
                canvas.fillPath();
              },
            ),
          ),
          if (d.text.isNotEmpty)
            pw.Positioned(
              left: 0,
              right: 0,
              top: d.textTopMm * _mm,
              child: pw.Text(
                d.text,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: e.fontSize, color: color),
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _placed(ReportElement e, pw.Widget child) =>
      pw.Positioned(left: e.x * _mm, top: e.y * _mm, child: child);

  pw.Widget _frame(ReportElement e, pw.Widget? child) => pw.Container(
    width: e.w * _mm,
    height: e.h * _mm,
    alignment: _alignment(e.align),
    padding: child == null ? null : const pw.EdgeInsets.symmetric(horizontal: 1.5 * _mm),
    decoration: pw.BoxDecoration(
      color: e.fill.isEmpty ? null : _color(e.fill),
      border: e.borderWidth > 0
          ? pw.Border.all(width: e.borderWidth * _mm, color: _color(e.color))
          : null,
    ),
    child: child,
  );

  pw.Widget _text(String text, ReportElement e, {bool oneLine = false}) =>
      pw.Text(
        text,
        maxLines: oneLine ? 1 : null,
        textAlign: _textAlign(e.align),
        style: pw.TextStyle(
          fontSize: e.fontSize,
          color: _color(e.color),
          fontWeight: e.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      );

  pw.Widget _table(ReportElement e, ReportResolver r, int page) {
    pw.Widget cell(String text, TableColumn c, {String fill = '', bool bold = false}) =>
        pw.Container(
          width: c.widthMm * _mm,
          height: e.rowHeight * _mm,
          alignment: _alignment(c.align),
          padding: const pw.EdgeInsets.symmetric(horizontal: 1.5 * _mm),
          decoration: pw.BoxDecoration(
            color: fill.isEmpty ? null : _color(fill),
            border: pw.Border.all(width: 0.2 * _mm, color: PdfColors.grey600),
          ),
          child: _text(text, e.copyWith(align: c.align, bold: bold || e.bold), oneLine: true),
        );

    final head = r.headerOf(e);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            for (var i = 0; i < e.columns.length; i++)
              cell(head[i], e.columns[i], fill: e.headerFill, bold: true),
          ],
        ),
        for (final row in r.rowsOnPage(e, page))
          pw.Row(
            children: [
              for (var i = 0; i < e.columns.length; i++) cell(row[i], e.columns[i]),
            ],
          ),
      ],
    );
  }

  PdfColor _color(String hex) {
    try {
      return PdfColor.fromHex(hex);
    } on Object {
      return PdfColors.black;
    }
  }

  pw.Alignment _alignment(TextAlignment a) => switch (a) {
    TextAlignment.left => pw.Alignment.centerLeft,
    TextAlignment.center => pw.Alignment.center,
    TextAlignment.right => pw.Alignment.centerRight,
  };

  pw.TextAlign _textAlign(TextAlignment a) => switch (a) {
    TextAlignment.left => pw.TextAlign.left,
    TextAlignment.center => pw.TextAlign.center,
    TextAlignment.right => pw.TextAlign.right,
  };
}
