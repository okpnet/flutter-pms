import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';

/// `#RRGGBB` を色にする(読めないときは黒)。
Color parseHex(String hex) {
  final m = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(hex);
  if (m == null) return Colors.black;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// 1 pt = 0.3528 mm。
const _ptToMm = 0.3528;

/// 用紙の上に要素を並べるデザインの画面(WYSIWYG)。文字は PDF と同じ [ReportResolver] が決める。
///
/// 要素は、クリックで選択、ドラッグで移動、右下の角で大きさの変更。用紙の余白は目安の枠で示す。
class DesignCanvas extends ScreenView<DesignerViewModel> {
  const DesignCanvas({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final t = vm.template;
    final z = vm.zoom;
    final resolver = vm.resolver;
    final m = t.page.marginMm;
    return ColoredBox(
      color: d.surfaceAlt,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: EdgeInsets.all(d.gapL),
            child: SizedBox(
              width: t.page.widthMm * z,
              height: t.page.heightMm * z,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => vm.select(null),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
                          border: Border.all(color: d.line),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: m * z,
                    top: m * z,
                    right: m * z,
                    bottom: m * z,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: d.accent.withValues(alpha: 0.35)),
                        ),
                      ),
                    ),
                  ),
                  for (final e in t.elements)
                    _DragBox(
                      key: ValueKey(e.id),
                      element: e,
                      zoom: z,
                      selected: e.id == vm.selectedId,
                      vm: vm,
                      child: _ElementContent(element: e, vm: vm, resolver: resolver, zoom: z),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DragBox extends StatefulWidget {
  const _DragBox({
    super.key,
    required this.element,
    required this.zoom,
    required this.selected,
    required this.vm,
    required this.child,
  });

  final ReportElement element;
  final double zoom;
  final bool selected;
  final DesignerViewModel vm;
  final Widget child;

  @override
  State<_DragBox> createState() => _DragBoxState();
}

class _DragBoxState extends State<_DragBox> {
  Offset _move = Offset.zero;
  Offset _size = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final z = widget.zoom;
    final vm = widget.vm;
    // 細い線でもつかめるように、当たり判定は最小 10 画素にする
    final hitW = (e.w * z).clamp(10, double.infinity).toDouble();
    final hitH = (e.h * z).clamp(10, double.infinity).toDouble();
    return Positioned(
      left: e.x * z,
      top: e.y * z,
      width: hitW,
      height: hitH,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => vm.select(e.id),
        onPanStart: (_) {
          _move = Offset.zero;
          vm.beginGesture(e.id);
        },
        onPanUpdate: (d) {
          _move += d.delta;
          vm.dragMove(_move.dx / z, _move.dy / z);
        },
        onPanEnd: (_) => vm.endGesture(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: 0, top: 0, child: widget.child),
            if (widget.selected) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(context).colorScheme.primary, width: 1.5),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -5,
                bottom: -5,
                width: 10,
                height: 10,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) {
                    _size = Offset.zero;
                    vm.beginGesture(e.id);
                  },
                  onPanUpdate: (d) {
                    _size += d.delta;
                    vm.dragResize(_size.dx / z, _size.dy / z);
                  },
                  onPanEnd: (_) => vm.endGesture(),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeDownRight,
                    child: ColoredBox(color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ElementContent extends StatelessWidget {
  const _ElementContent({
    required this.element,
    required this.vm,
    required this.resolver,
    required this.zoom,
  });

  final ReportElement element;
  final DesignerViewModel vm;
  final ReportResolver resolver;
  final double zoom;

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
    color: parseHex(e.color),
    fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
    height: 1.1,
  );

  String _text(ReportElement e) {
    switch (e.kind) {
      case ElementKind.field:
        return vm.showData ? resolver.textOf(e, page: vm.previewPage) : '‹${e.binding}›';
      case ElementKind.text:
        return vm.showData ? resolver.textOf(e, page: vm.previewPage) : e.text;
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
        ? Border.all(color: parseHex(e.color), width: (e.borderWidth * zoom).clamp(0.5, 6).toDouble())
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
            color: e.fill.isEmpty ? null : parseHex(e.fill),
            border: border,
          ),
          child: Text(_text(e), style: _style(e), textAlign: _textAlign(e.align)),
        );
      case ElementKind.rect:
        return Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: e.fill.isEmpty ? null : parseHex(e.fill), border: border),
        );
      case ElementKind.line:
        final horizontal = e.w >= e.h;
        final t = ((e.borderWidth <= 0 ? 0.2 : e.borderWidth) * zoom).clamp(1, 20).toDouble();
        return Container(
          width: horizontal ? w : t,
          height: horizontal ? t : h,
          color: parseHex(e.color),
        );
      case ElementKind.table:
        return _table(e);
    }
  }

  Widget _table(ReportElement e) {
    Widget cell(String text, TableColumn c, {String fill = '', bool bold = false}) => Container(
      width: c.widthMm * zoom,
      height: e.rowHeight * zoom,
      alignment: _alignment(c.align),
      padding: EdgeInsets.symmetric(horizontal: 1.5 * zoom),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: fill.isEmpty ? null : parseHex(fill),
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
    final rows = vm.showData ? resolver.rowsOnPage(e, vm.previewPage) : const <List<String>>[];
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
              if (!vm.showData)
                Row(
                  children: [
                    for (final c in e.columns) cell('‹${c.field}›', c),
                  ],
                ),
              for (final row in rows)
                Row(
                  children: [
                    for (var i = 0; i < e.columns.length; i++) cell(row[i], e.columns[i]),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
