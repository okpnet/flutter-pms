import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'axis_scale.dart';
import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';
import 'overlay_axes.dart';

/// バー+ライン(金額など)。棒は区分ごとの積み上げ(左の軸)、折れ線はその区切り(時点)の値(マーク付き。累計ではない)。
/// 折れ線は、棒と同じ単位なら左の軸を共有し([BarLineData.sharedAxis])、別の単位なら右に別の軸を出す。
///
/// `fl_chart` は棒と折れ線を 1 つのグラフにできないため、同じ大きさの [BarChart]・[LineChart] を重ねる
/// (軸の予約幅・範囲をそろえる。[OverlayAxes])。触れた棒に、区分ごとの値と折れ線の値を出す。
/// 区切りが多く幅が狭いときは、棒・点を細く小さくする(重ならないように)。
class BarLineGraph extends StatelessWidget {
  const BarLineGraph({
    super.key,
    required this.title,
    required this.data,
    this.valueFormat,
    this.markRadius,
    this.valueAxisName,
    this.lineAxisName,
    this.categoryAxisName,
    this.minWidth = GraphFrame.defaultMinWidth,
    this.unavailableText,
  });

  /// 最小の幅(これより狭いときは「表示できません」)。
  final double minWidth;

  /// 「表示できません」の文字(ローカライズした文字を渡す)。
  final String? unavailableText;

  /// 折れ線のマークの半径。null は [GraphTheme.pointRadius](標準)。区切りが多く幅が狭いときは、重ならないように小さくなる。
  final double? markRadius;

  /// 軸の名前(ローカライズした文字を渡す)。棒の軸(左)・折れ線の軸(右。軸を共有するときは出さない)・横軸。
  final String? valueAxisName;
  final String? lineAxisName;
  final String? categoryAxisName;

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
      leftAxisName: valueAxisName,
      rightAxisName: data.sharedAxis ? null : lineAxisName,
      bottomAxisName: categoryAxisName,
      minWidth: minWidth,
      unavailableText: unavailableText,
      legend: [
        for (var i = 0; i < data.stacks.length; i++)
          GraphLegendEntry(
            label: data.stacks[i].label,
            color: graph.seriesColor(i),
          ),
        GraphLegendEntry(
          label: data.line.label,
          color: lineColor,
          line: true,
          markRadius: markRadius,
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = _axes.slotWidth(
            constraints.maxWidth,
            data.categories.length,
          );
          final fit = slot > 0;
          return _chart(
            graph,
            scheme,
            lineColor,
            barWidth: fit
                ? math.min(graph.barWidth, slot * 0.7)
                : graph.barWidth,
            dotRadius: fit
                ? math.min(
                    markRadius ?? graph.pointRadius,
                    math.max(2.0, slot * 0.3),
                  )
                : markRadius ?? graph.pointRadius,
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
    final values = data.line.values;
    final shared = data.sharedAxis;
    // 軸を共有するときは、棒と折れ線の両方が収まる 1 つの目盛り
    final left = AxisScale.nice(shared ? [...totals, ...values] : totals);
    final right = shared ? left : AxisScale.nice(values);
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
          categories: data.categories,
          leftFormat: valueFormat,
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
                  for (final s in data.stacks)
                    '${s.label}: ${fmt(s.values[i])}',
                  '${data.line.label}: ${fmt(values[i])}',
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
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(graph.barRadius),
                  ),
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
        // 右の軸の目盛りは、折れ線のグラフ自身(自分の範囲)で出す。棒のグラフに出すと、範囲がずれる
        titlesData: _axes.overlay(
          graph,
          rightScale: shared ? null : right,
          rightFormat: valueFormat,
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < values.length; i++)
                FlSpot(i.toDouble(), values[i]),
            ],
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
