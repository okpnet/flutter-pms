import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:report_template/report_template.dart';
import 'package:report_view/report_view.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';

/// 用紙の上に要素を並べるデザインの画面(WYSIWYG)。文字・バーコードの形は `report_view`(PDF と同じ計算)。
///
/// 要素は、クリックで選択(Ctrl/Shift + クリックで複数選択。最初に選んだものが基準)、ドラッグで移動(選んだ全部が一緒に動く)、
/// 1 つだけを選んでいるとき、右下の角で大きさの変更。用紙の余白は目安の枠で示す。
class DesignCanvas extends ScreenView<DesignerViewModel> {
  const DesignCanvas({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    return ColoredBox(
      color: d.surfaceAlt,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: EdgeInsets.all(d.gapL),
            child: ReportPageView(
              template: vm.template,
              resolver: vm.resolver,
              zoom: vm.zoom,
              page: vm.previewPage,
              showData: vm.showData,
              showMarginGuide: true,
              showBands: true,
              guideColor: d.accent,
              onBackgroundTap: () => vm.select(null),
              // 2 ページ目以降(表の続きのプレビュー)は、見るだけ
              elementBuilder: vm.isContinuationPreview
                  ? null
                  : (context, e, content) => _DragBox(
                key: ValueKey(e.id),
                element: e,
                zoom: vm.zoom,
                vm: vm,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

bool get _additiveKey =>
    HardwareKeyboard.instance.isControlPressed ||
    HardwareKeyboard.instance.isShiftPressed;

class _DragBox extends StatefulWidget {
  const _DragBox({
    super.key,
    required this.element,
    required this.zoom,
    required this.vm,
    required this.child,
  });

  final ReportElement element;
  final double zoom;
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
    final selected = vm.isSelected(e.id);
    final anchor = vm.isMulti && vm.anchorId == e.id;
    final color = Theme.of(context).colorScheme.primary;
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
        onTap: () => vm.select(e.id, additive: _additiveKey),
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
            if (selected)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // 基準の要素は、太い枠で示す
                      border: Border.all(
                        color: anchor ? Colors.deepOrange : color,
                        width: anchor ? 2.5 : 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            if (selected && !vm.isMulti)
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
                    child: ColoredBox(color: color),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
