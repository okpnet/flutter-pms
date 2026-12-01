import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';

/// `#RRGGBB` を色にする(読めないときは黒)。
Color parseHexColor(String hex) {
  final m = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(hex);
  if (m == null) return Colors.black;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// 1 pt = 0.3528 mm。
const _ptToMm = 0.3528;

/// 帳票の 1 つの要素の表示(幅 × 高さ = 要素の大きさ × 拡大)。
///
/// 文字・表の行・バーコードの形は、PDF と同じ [ReportResolver]・[BarcodeLayout] の結果で描く
/// (画面と PDF で別々に作らない)。[showData] が偽のとき、値・バーコードのデータの代わりにパスを出す。
class ReportElementView extends StatelessWidget {
  const ReportElementView({
    super.key,
    required this.element,
    required this.resolver,
    required this.zoom,
    this.page = 1,
    this.showData = true,
  });

  final ReportElement element;
  final ReportResolver resolver;

  /// 1 mm あたりの画素数。
  final double zoom;

  /// 表示するページ(1 始まり。表の行・`{page}` に使う)。
  final int page;
  final bool showData;

  Alignment _alignment(TextAlignment a) => switch (a) {
    TextAlignment.left => Alignment.centerLeft,
    TextAlignment.center => Alignment.center,
    TextAlignment.right => Alignment.centerRight,
  };

  TextAlign _textAlign(TextAlignment a) => switch (a) {
    TextAlignment.left => TextAlign.left,
    TextAlignment.center => TextAlign.center,
    TextAlignment.right => TextAlign.right,
  };

  TextStyle _style(ReportElement e) => TextStyle(
    fontSize: e.fontSize * _ptToMm * zoom,
    color: parseHexColor(e.color),
    fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
    height: 1.1,
  );

  String _text(ReportElement e) {
    switch (e.kind) {
      case ElementKind.field:
        return showData ? resolver.textOf(e, page: page) : '‹${e.binding}›';
      case ElementKind.text:
        return showData ? resolver.textOf(e, page: page) : e.text;
      case ElementKind.label:
        return resolver.textOf(e);
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = element;
    final w = e.w * zoom;
    final h = e.h * zoom;
    final border = e.borderWidth > 0
        ? Border.all(
            color: parseHexColor(e.color),
            width: (e.borderWidth * zoom).clamp(0.5, 6).toDouble(),
          )
        : null;
    switch (e.kind) {
      case ElementKind.text:
      case ElementKind.label:
      case ElementKind.field:
        return Container(
          width: w,
          height: h,
          alignment: _alignment(e.align),
          padding: EdgeInsets.symmetric(horizontal: 1.5 * zoom),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: e.fill.isEmpty ? null : parseHexColor(e.fill),
            border: border,
          ),
          child: Text(
            _text(e),
            style: _style(e),
            textAlign: _textAlign(e.align),
          ),
        );
      case ElementKind.rect:
        return Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: e.fill.isEmpty ? null : parseHexColor(e.fill),
            border: border,
          ),
        );
      case ElementKind.line:
        final horizontal = e.w >= e.h;
        final t = ((e.borderWidth <= 0 ? 0.2 : e.borderWidth) * zoom)
            .clamp(1, 20)
            .toDouble();
        return Container(
          width: horizontal ? w : t,
          height: horizontal ? t : h,
          color: parseHexColor(e.color),
        );
      case ElementKind.table:
        return _table(e);
      case ElementKind.barcode:
        return _barcode(e);
    }
  }

  Widget _barcode(ReportElement e) {
    final d = showData
        ? resolver.barcodeOf(e, page: page)
        : BarcodeLayout.layout(e, e.barcodeKind.worstCase(e.maxLength));
    return SizedBox(
      width: e.w * zoom,
      height: e.h * zoom,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BarsPainter(d.bars, zoom, parseHexColor(e.color)),
            ),
          ),
          if (!d.valid)
            Positioned.fill(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Icon(
                  Icons.error_outline,
                  color: Colors.red.shade300,
                  size: (e.h * zoom).clamp(8, 24).toDouble(),
                ),
              ),
            ),
          if (d.text.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              top: d.textTopMm * zoom,
              child: Text(
                d.text,
                maxLines: 1,
                overflow: TextOverflow.clip,
                textAlign: TextAlign.center,
                style: _style(e),
              ),
            ),
        ],
      ),
    );
  }

  Widget _table(ReportElement e) {
    Widget cell(
      String text,
      TableColumn c, {
      String fill = '',
      bool bold = false,
    }) => Container(
      width: c.widthMm * zoom,
      height: e.rowHeight * zoom,
      alignment: _alignment(c.align),
      padding: EdgeInsets.symmetric(horizontal: 1.5 * zoom),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: fill.isEmpty ? null : parseHexColor(fill),
        border: Border.all(color: Colors.grey.shade600, width: 0.5),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: _style(e.copyWith(bold: bold || e.bold)),
        textAlign: _textAlign(c.align),
      ),
    );

    final head = resolver.headerOf(e);
    final rows = showData
        ? resolver.rowsOnPage(e, page)
        : const <List<String>>[];
    return SizedBox(
      width: e.w * zoom,
      height: e.h * zoom,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 0; i < e.columns.length; i++)
                    cell(head[i], e.columns[i], fill: e.headerFill, bold: true),
                ],
              ),
              if (!showData)
                Row(
                  children: [for (final c in e.columns) cell('‹${c.field}›', c)],
                ),
              for (final row in rows)
                Row(
                  children: [
                    for (var i = 0; i < e.columns.length; i++)
                      cell(row[i], e.columns[i]),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter(this.bars, this.zoom, this.color);

  final List<BarRect> bars;
  final double zoom;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (final b in bars) {
      canvas.drawRect(
        Rect.fromLTWH(b.left * zoom, b.top * zoom, b.width * zoom, b.height * zoom),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.bars != bars || old.zoom != zoom || old.color != color;
}
