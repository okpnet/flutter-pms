import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';

import 'report_element_view.dart';

/// 帳票の 1 ページの表示(用紙 + すべての要素)。用紙の大きさは、定義の用紙 × [zoom]。
///
/// [elementBuilder] で、要素ごとの見た目・操作(デザイナーの選択・ドラッグ)を差し込める。返す部品は、
/// 用紙の中の位置([ReportElement.x]・[ReportElement.y] × [zoom])に置くこと(既定は [Positioned] で置く)。
class ReportPageView extends StatelessWidget {
  const ReportPageView({
    super.key,
    required this.template,
    required this.resolver,
    this.zoom = 3,
    this.page = 1,
    this.showData = true,
    this.showMarginGuide = false,
    this.guideColor,
    this.elementBuilder,
    this.onBackgroundTap,
  });

  final ReportTemplate template;
  final ReportResolver resolver;
  final double zoom;
  final int page;
  final bool showData;

  /// 余白(印刷できる範囲の目安)の枠を出すか。
  final bool showMarginGuide;
  final Color? guideColor;

  /// 要素の組み立て。[content] は、要素の中身の表示。
  final Widget Function(
    BuildContext context,
    ReportElement element,
    Widget content,
  )?
  elementBuilder;

  /// 用紙の何もないところを押したとき。
  final VoidCallback? onBackgroundTap;

  @override
  Widget build(BuildContext context) {
    final m = template.page.marginMm;
    return SizedBox(
      width: template.page.widthMm * zoom,
      height: template.page.heightMm * zoom,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onBackgroundTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: const [
                    BoxShadow(blurRadius: 6, color: Colors.black26),
                  ],
                  border: Border.all(color: Colors.black12),
                ),
              ),
            ),
          ),
          if (showMarginGuide)
            Positioned(
              left: m * zoom,
              top: m * zoom,
              right: m * zoom,
              bottom: m * zoom,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: (guideColor ?? Colors.blue).withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ),
          for (final e in template.elements)
            _build(context, e),
        ],
      ),
    );
  }

  Widget _build(BuildContext context, ReportElement e) {
    final content = ReportElementView(
      key: ValueKey('content-${e.id}'),
      element: e,
      resolver: resolver,
      zoom: zoom,
      page: page,
      showData: showData,
    );
    final builder = elementBuilder;
    if (builder != null) return builder(context, e, content);
    return Positioned(left: e.x * zoom, top: e.y * zoom, child: content);
  }
}
