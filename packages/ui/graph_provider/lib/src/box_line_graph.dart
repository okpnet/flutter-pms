import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'axis_scale.dart';
import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';
import 'overlay_axes.dart';

/// 箱ひげ+ライン(率など)。箱は四分位(Q1〜Q3)、中央値の線、ひげは最小〜最大(偏差の見え方)。
/// 折れ線(平均など)をマーク付きで重ねる。
///
/// `fl_chart` には箱ひげが無いため、箱は [BarChart](`fromY`〜`toY`)、ひげ・中央値・折れ線は同じ大きさの
/// [LineChart] を重ねて描く([OverlayAxes])。軸は 1 本(左)。
class BoxLineGraph extends StatelessWidget {
  const BoxLineGraph({
    super.key,
    required this.title,
    required this.data,
    this.valueFormat,
    this.boxLabel = '',
    this.markRadius,
    this.valueAxisName,
    this.categoryAxisName,
    this.minWidth = GraphFrame.defaultMinWidth,
    this.unavailableText,
  });

  /// 最小の幅(これより狭いときは「表示できません」)。
  final double minWidth;

  /// 「表示できません」の文字(ローカライズした文字を渡す)。
  final String? unavailableText;

  /// 折れ線のマークの半径。null は [GraphTheme.pointRadius](標準)。
  final double? markRadius;

  /// 軸の名前(ローカライズした文字を渡す)。縦軸・横軸。
  final String? valueAxisName;
  final String? categoryAxisName;

  final String title;
  final BoxLineData data;

  /// 値の表示(軸・吹き出し)。率なら `(v) => '${v.toStringAsFixed(1)}%'` など。
  final String Function(double)? valueFormat;

  /// 凡例に出す箱の名前(空なら箱の凡例は出さない)。
  final String boxLabel;

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    const axes = OverlayAxes(rightReserved: 12);
    final n = data.categories.length;
    String fmt(double v) => valueFormat?.call(v) ?? compactNumber(v);
    final scale = AxisScale.nice([
      for (final b in data.boxes) ...[b.min, b.max],
      ...data.line.values,
    ], zeroBased: false);
    final boxColor = graph.seriesColor(0);
    final lineColor = graph.seriesColor(1);

    BarChart barsOf(double boxWidth) => BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        minY: scale.min,
        maxY: scale.max,
        gridData: axes.grid(graph, scale),
        borderData: axes.axisBorder(graph),
        titlesData: axes.visible(
          graph,
          left: scale,
          categories: data.categories,
          leftFormat: fmt,
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => scheme.surfaceContainerHighest,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 200,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final b = data.boxes[group.x];
              return BarTooltipItem(
                [
                  data.categories[group.x],
                  'max ${fmt(b.max)}',
                  'Q3 ${fmt(b.q3)}',
                  'median ${fmt(b.median)}',
                  'Q1 ${fmt(b.q1)}',
                  'min ${fmt(b.min)}',
                  '${data.line.label}: ${fmt(data.line.values[group.x])}',
                ].join('\n'),
                graph.labelStyle.copyWith(color: scheme.onSurface),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < n; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  fromY: data.boxes[i].q1,
                  toY: data.boxes[i].q3,
                  width: boxWidth,
                  color: boxColor.withValues(alpha: 0.35),
                  borderSide: BorderSide(
                    color: boxColor,
                    width: graph.boxBorderWidth,
                  ),
                  borderRadius: BorderRadius.circular(graph.barRadius * 0.5),
                ),
              ],
            ),
        ],
      ),
    );

    return GraphFrame(
      title: title,
      leftAxisName: valueAxisName,
      bottomAxisName: categoryAxisName,
      minWidth: minWidth,
      unavailableText: unavailableText,
      legend: [
        if (boxLabel.isNotEmpty)
          GraphLegendEntry(label: boxLabel, color: boxColor),
        GraphLegendEntry(
          label: data.line.label,
          color: lineColor,
          line: true,
          markRadius: markRadius,
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 箱の半幅を X の単位(1 分類 = 1)にする(中央値の線を箱の幅にそろえるため)
          final measured = axes.slotWidth(constraints.maxWidth, n);
          final slot = measured > 0 ? measured : 1.0;
          final boxWidth = measured > 0
              ? math.min(graph.barWidth, slot * 0.7)
              : graph.barWidth;
          final dotRadius = measured > 0
              ? math.min(
                  markRadius ?? graph.pointRadius,
                  math.max(2.0, slot * 0.3),
                )
              : markRadius ?? graph.pointRadius;
          final half = (boxWidth / 2) / slot;
          LineChartBarData segment(
            double x0,
            double y0,
            double x1,
            double y1,
            Color c,
            double w,
          ) => LineChartBarData(
            spots: [FlSpot(x0, y0), FlSpot(x1, y1)],
            color: c,
            barWidth: w,
            isCurved: false,
            dotData: const FlDotData(show: false),
          );
          final line = LineChart(
            LineChartData(
              minX: -0.5,
              maxX: n - 0.5,
              minY: scale.min,
              maxY: scale.max,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: axes.overlay(graph),
              lineTouchData: const LineTouchData(enabled: false),
              lineBarsData: [
                for (var i = 0; i < n; i++) ...[
                  // ひげ(箱の外側だけ)と、その先の横線
                  segment(
                    i.toDouble(),
                    data.boxes[i].min,
                    i.toDouble(),
                    data.boxes[i].q1,
                    graph.labelColor,
                    graph.whiskerWidth,
                  ),
                  segment(
                    i.toDouble(),
                    data.boxes[i].q3,
                    i.toDouble(),
                    data.boxes[i].max,
                    graph.labelColor,
                    graph.whiskerWidth,
                  ),
                  segment(
                    i - half * 0.5,
                    data.boxes[i].min,
                    i + half * 0.5,
                    data.boxes[i].min,
                    graph.labelColor,
                    graph.whiskerWidth,
                  ),
                  segment(
                    i - half * 0.5,
                    data.boxes[i].max,
                    i + half * 0.5,
                    data.boxes[i].max,
                    graph.labelColor,
                    graph.whiskerWidth,
                  ),
                  // 中央値(箱の幅いっぱい)
                  segment(
                    i - half,
                    data.boxes[i].median,
                    i + half,
                    data.boxes[i].median,
                    boxColor,
                    graph.whiskerWidth * 1.6,
                  ),
                ],
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < n; i++)
                      FlSpot(i.toDouble(), data.line.values[i]),
                  ],
                  color: lineColor,
                  barWidth: graph.lineWidth,
                  isCurved: false,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) => markDot(
                      graph,
                      lineColor,
                      scheme.surface,
                      radius: dotRadius,
                    ),
                  ),
                ),
              ],
            ),
          );
          return Stack(
            children: [
              Positioned.fill(child: barsOf(boxWidth)),
              Positioned.fill(child: IgnorePointer(child: line)),
            ],
          );
        },
      ),
    );
  }
}
