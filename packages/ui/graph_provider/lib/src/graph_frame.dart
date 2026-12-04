import 'package:flutter/material.dart';

import 'graph_theme.dart';

/// 凡例の 1 件。[line] が true のときは線(折れ線)、false は四角(棒・面)の印。
@immutable
class GraphLegendEntry {
  const GraphLegendEntry({
    required this.label,
    required this.color,
    this.line = false,
    this.markRadius,
  });

  final String label;
  final Color color;
  final bool line;

  /// 線の印(マーク)の半径。null は [GraphTheme.pointRadius]。
  final double? markRadius;
}

/// 凡例を置く位置(枠の上・左・右)。左・右は縦に並べる。
enum GraphLegendPosition { top, left, right }

/// グラフの枠。**高さは幅の 1/3**(幅は置く側が決める。ダッシュボードでは全幅の 1/1・1/2)。
/// 上部の中央に表題、その下に凡例、残りにグラフ([child])を置く。
///
/// 色・文字は [GraphTheme]。凡例は、色だけで区分を伝えないための併記。
class GraphFrame extends StatelessWidget {
  const GraphFrame({
    super.key,
    required this.title,
    required this.child,
    this.legend = const [],
    this.legendPosition = GraphLegendPosition.top,
    this.leftAxisName,
    this.rightAxisName,
    this.bottomAxisName,
  });

  /// 凡例の位置(標準は上)。
  final GraphLegendPosition legendPosition;

  /// 軸の名前(ローカライズした文字を呼び出し側が渡す)。左の軸の上・右の軸の上・横軸の下に出す。null・空は出さない。
  final String? leftAxisName;
  final String? rightAxisName;
  final String? bottomAxisName;

  /// 表題(上部の中央)。
  final String title;

  /// 凡例。空のときは出さない。
  final List<GraphLegendEntry> legend;

  /// グラフ本体。
  final Widget child;

  /// 高さと幅の比(高さ = 幅 × この値)。
  static const heightRatio = 1 / 3;

  static bool _has(String? s) => s != null && s.isNotEmpty;

  Widget _sideLegend(GraphTheme graph) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in legend)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: _LegendItem(entry: e, graph: graph),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return SizedBox(
          width: width,
          height: width * heightRatio,
          child: Card(
            key: const ValueKey('graphFrame'),
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    key: const ValueKey('graphTitle'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: graph.titleStyle,
                  ),
                  if (legend.isNotEmpty &&
                      legendPosition == GraphLegendPosition.top) ...[
                    const SizedBox(height: 2),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      children: [
                        for (final e in legend)
                          _LegendItem(entry: e, graph: graph),
                      ],
                    ),
                  ],
                  if (_has(leftAxisName) || _has(rightAxisName))
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            leftAxisName ?? '',
                            key: const ValueKey('graphLeftAxisName'),
                            style: graph.labelStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            rightAxisName ?? '',
                            key: const ValueKey('graphRightAxisName'),
                            style: graph.labelStyle,
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Expanded(
                    child:
                        legend.isNotEmpty &&
                            legendPosition != GraphLegendPosition.top
                        ? Row(
                            children: [
                              if (legendPosition == GraphLegendPosition.left)
                                _sideLegend(graph),
                              Expanded(child: child),
                              if (legendPosition == GraphLegendPosition.right)
                                _sideLegend(graph),
                            ],
                          )
                        : child,
                  ),
                  if (_has(bottomAxisName))
                    Text(
                      bottomAxisName!,
                      key: const ValueKey('graphBottomAxisName'),
                      textAlign: TextAlign.center,
                      style: graph.labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.entry, required this.graph});

  final GraphLegendEntry entry;
  final GraphTheme graph;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        entry.line
            ? SizedBox(
                width: 16,
                height: 10,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(height: graph.lineWidth, color: entry.color),
                    Container(
                      width: (entry.markRadius ?? graph.pointRadius) * 1.6,
                      height: graph.pointRadius * 1.6,
                      decoration: BoxDecoration(
                        color: entry.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: entry.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
        const SizedBox(width: 4),
        Text(entry.label, style: graph.labelStyle),
      ],
    );
  }
}
