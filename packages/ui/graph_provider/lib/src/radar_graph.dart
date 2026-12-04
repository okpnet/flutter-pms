import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';

/// レーダーチャート(担当者の力量など)。複数のデータ([panels])を、横に並べた複数のレーダーチャートで出す。
///
/// - 1 つのレーダーチャートに 1 つのサブタイトル([RadarData.subtitle])。
/// - 並べる数は [columns](幅が 1/2 のとき 2、1/1 のとき 4。使う側が決める。[RadarGraph.columnsForHalf]・
///   [RadarGraph.columnsForFull])。[panels] がそれより多いときは、先頭から [columns] 個だけ出す。
/// - 系列の色は [GraphTheme.palette] の順(系列の番号が同じなら、どのレーダーでも同じ色)。
///   凡例は枠で 1 つにまとめ、位置は [legendPosition](左・右・上)で選ぶ。
class RadarGraph extends StatelessWidget {
  const RadarGraph({
    super.key,
    required this.title,
    required this.panels,
    this.columns = columnsForHalf,
    this.legendPosition = GraphLegendPosition.right,
    this.minWidth = GraphFrame.defaultMinWidth,
    this.unavailableText,
  }) : assert(columns > 0);

  final String title;

  /// レーダーチャートごとのデータ。
  final List<RadarData> panels;

  /// 横に並べる数。
  final int columns;

  /// 凡例の位置(左・右・上)。
  final GraphLegendPosition legendPosition;

  /// 最小の幅(これより狭いときは「表示できません」)。[GraphFrame.minWidth]。
  final double minWidth;

  /// 「表示できません」の文字(ローカライズした文字を渡す)。
  final String? unavailableText;

  /// レーダー 1 つに必要な最小の幅。幅が足りないときは、[columns] より少なく並べる(あふれさせない)。
  static const minPanelWidth = 150.0;

  /// 幅が 1/2 のときの並べる数。
  static const columnsForHalf = 2;

  /// 幅が 1/1 のときの並べる数。
  static const columnsForFull = 4;

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    final shown = panels.take(columns).toList();
    // 凡例は、系列がいちばん多いデータの並び(色は系列の番号)
    final legendSource = shown.isEmpty
        ? const <GraphSeries>[]
        : shown
              .reduce((a, b) => b.series.length > a.series.length ? b : a)
              .series;
    return GraphFrame(
      title: title,
      legendPosition: legendPosition,
      minWidth: minWidth,
      unavailableText: unavailableText,
      legend: [
        for (var i = 0; i < legendSource.length; i++)
          GraphLegendEntry(
            label: legendSource[i].label,
            color: graph.seriesColor(i),
          ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 幅に収まる数だけ並べる(最低 1 つ)
          final fit = constraints.maxWidth.isFinite
              ? (constraints.maxWidth ~/ minPanelWidth).clamp(1, columns)
              : columns;
          return Row(
            children: [
              for (final p in shown.take(fit))
                Expanded(
                  child: _Panel(data: p, graph: graph),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.data, required this.graph});

  final RadarData data;
  final GraphTheme graph;

  @override
  Widget build(BuildContext context) {
    final sub = data.subtitle;
    // 軸の名前(チャートの外側に出る)が切れないように、チャートの上下に文字 1 行分の余白を取る
    final pad = (graph.labelStyle.fontSize ?? 12) * 1.6;
    return Column(
      children: [
        if (sub != null && sub.isNotEmpty)
          Text(
            sub,
            key: const ValueKey('radarSubtitle'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: graph.labelStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: pad),
            child: RadarChart(
              RadarChartData(
                radarShape: RadarShape.polygon,
                tickCount: graph.ringCount,
                ticksTextStyle: graph.labelStyle.copyWith(
                  color: Colors.transparent,
                ),
                tickBorderData: BorderSide(
                  color: graph.gridColor,
                  width: graph.gridWidth,
                ),
                gridBorderData: BorderSide(
                  color: graph.gridColor,
                  width: graph.gridWidth,
                ),
                radarBorderData: BorderSide(
                  color: graph.axisColor,
                  width: graph.gridWidth,
                ),
                titleTextStyle: graph.labelStyle,
                titlePositionPercentageOffset: 0.12,
                getTitle: (index, angle) =>
                    RadarChartTitle(text: data.axes[index]),
                dataSets: [
                  for (var i = 0; i < data.series.length; i++)
                    RadarDataSet(
                      fillColor: graph
                          .seriesColor(i)
                          .withValues(alpha: graph.radarFillOpacity),
                      borderColor: graph.seriesColor(i),
                      borderWidth: graph.radarBorderWidth,
                      entryRadius: graph.pointRadius * 1.2,
                      dataEntries: [
                        for (final v in data.series[i].values)
                          RadarEntry(value: v),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
