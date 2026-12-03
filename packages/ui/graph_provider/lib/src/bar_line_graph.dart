import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'axis_scale.dart';
import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';
import 'overlay_axes.dart';

/// 累積バー+ライン(金額など)。棒は区分ごとの積み上げ(左の軸)、折れ線は合計の累計(マーク付き。右の軸)。
///
/// `fl_chart` は棒と折れ線を 1 つのグラフにできないため、同じ大きさの [BarChart]・[LineChart] を重ねる
/// (軸の予約幅・範囲をそろえる。[OverlayAxes])。触れた棒に、区分ごとの値と累計を出す。
/// 区切りが多く幅が狭いときは、棒・点を細く小さくする(重ならないように)。
class BarLineGraph extends StatelessWidget {
  const BarLineGraph({
    super.key,
    required this.title,
    required this.data,
    this.valueFormat,
  });

  final String title;
  final BarLineData data;

  /// 値の表示(吹き出し)。無いときは短縮した数字(1.2K)。通貨の記号などは呼び出し側が付ける。
  final String Function(double)? valueFormat;

  static const _axes = OverlayAxes();

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lineColor = graph.seriesColor(data.stacks.length);
    return GraphFrame(
      title: title,
      legend: [
        for (var i = 0; i < data.stacks.length; i++)
          GraphLegendEntry(label: data.stacks[i].label, color: graph.seriesColor(i)),
        GraphLegendEntry(label: data.cumulativeLabel, color: lineColor, line: true),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = _axes.slotWidth(constraints.maxWidth, data.categories.length);
          final fit = slot > 0;
          return _chart(
            graph,
            scheme,
            lineColor,
            barWidth: fit ? math.min(graph.barWidth, slot * 0.7) : graph.barWidth,
            dotRadius: fit ? math.min(graph.pointRadius, math.max(2.0, slot * 0.3)) : graph.pointRadius,
          );
        },
      ),
    );
  }

  Widget _chart(
    GraphTheme graph,
    ColorScheme scheme,
    Color lineColor, {
    required double barWidth,
    required double dotRadius,
  }) {
    final totals = data.totals;
    final cumulative = data.cumulative;
    final left = AxisScale.nice(totals);
    final right = AxisScale.nice(cumulative);
    String fmt(double v) => valueFormat?.call(v) ?? compactNumber(v);

    final bars = BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        minY: left.min,
        maxY: left.max,
        gridData: _axes.grid(graph, left),
        borderData: _axes.axisBorder(graph),
        titlesData: _axes.visible(
          graph,
          left: left,
          right: right,
          categories: data.categories,
          leftFormat: valueFormat,
          rightFormat: valueFormat,
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => scheme.surfaceContainerHighest,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 200,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final i = group.x;
              return BarTooltipItem(
                [
                  data.categories[i],
                  for (final s in data.stacks) '${s.label}: ${fmt(s.values[i])}',
                  '${data.cumulativeLabel}: ${fmt(cumulative[i])}',
                ].join('\n'),
                graph.labelStyle.copyWith(color: scheme.onSurface),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < data.categories.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: totals[i],
                  width: barWidth,
                  color: graph.seriesColor(0),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(graph.barRadius)),
                  rodStackItems: _stackItems(graph, i),
                ),
              ],
            ),
        ],
      ),
    );

    final line = LineChart(
      LineChartData(
        minX: -0.5,
        maxX: data.categories.length - 0.5,
        minY: right.min,
        maxY: right.max,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: _axes.overlay(graph),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < cumulative.length; i++) FlSpot(i.toDouble(), cumulative[i])],
            color: lineColor,
            barWidth: graph.lineWidth,
            isCurved: false,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, index) =>
                  markDot(graph, lineColor, scheme.surface, radius: dotRadius),
            ),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: bars),
        Positioned.fill(child: IgnorePointer(child: line)),
      ],
    );
  }

  List<BarChartRodStackItem> _stackItems(GraphTheme graph, int i) {
    final items = <BarChartRodStackItem>[];
    var from = 0.0;
    for (var s = 0; s < data.stacks.length; s++) {
      final to = from + data.stacks[s].values[i];
      items.add(BarChartRodStackItem(from, to, graph.seriesColor(s)));
      from = to;
    }
    return items;
  }
}
