import 'package:flutter/material.dart';

import 'graph_theme.dart';

/// 凡例の 1 件。[line] が true のときは線(折れ線)、false は四角(棒・面)の印。
@immutable
class GraphLegendEntry {
  const GraphLegendEntry({
    required this.label,
    required this.color,
    this.line = false,
  });

  final String label;
  final Color color;
  final bool line;
}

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
  });

  /// 表題(上部の中央)。
  final String title;

  /// 凡例。空のときは出さない。
  final List<GraphLegendEntry> legend;

  /// グラフ本体。
  final Widget child;

  /// 高さと幅の比(高さ = 幅 × この値)。
  static const heightRatio = 1 / 3;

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
                  if (legend.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      children: [
                        for (final e in legend) _LegendItem(entry: e, graph: graph),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Expanded(child: child),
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
                      width: graph.pointRadius * 1.6,
                      height: graph.pointRadius * 1.6,
                      decoration: BoxDecoration(color: entry.color, shape: BoxShape.circle),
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
