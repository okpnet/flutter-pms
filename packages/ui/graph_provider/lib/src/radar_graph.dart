import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';

/// レーダーチャート(担当者の力量など)。複数のデータ([panels])を、横に並べた複数のレーダーチャートで出す。
///
/// - 1 つのレーダーチャートに 1 つのサブタイトル([RadarData.subtitle])。
/// - 並べる数(1 行)は [columns](幅が 1/2 のとき 2、1/1 のとき 4。使う側が決める。[RadarGraph.columnsForHalf]・
///   [RadarGraph.columnsForFull])。[panels] がそれより多いときは、先頭から [columns] 個だけ出す。
///   幅が足りないときは、1 行の数を減らして**折り返す**(2 行以上のときの枠の高さは [GraphFrame.rows])。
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

  /// レーダー 1 つに必要な最小の幅。幅が足りないときは、1 行に並べる数を [columns] より減らし、残りは次の行へ折り返す。
  static const minPanelWidth = 150.0;

  /// 幅が 1/2 のときの並べる数。
  static const columnsForHalf = 2;

  /// 幅が 1/1 のときの並べる数。
  static const columnsForFull = 4;

  /// 横に収まる数(1 つ [minPanelWidth] 以上。最低 1)。[width] は枠の幅。
  int _fit(double width, double side) =>
      ((width - 24 - side) ~/ minPanelWidth).clamp(1, columns);

  /// 凡例を横に置く幅の目安(枠の幅から引く)。
  static const sideLegendWidth = 96.0;

  /// これより狭い幅では、凡例を上にする(レーダーに幅を使うため)。
  static const narrowWidth = 500.0;

  /// レーダー 1 行(サブタイトル・軸名を含む)の高さの範囲。高さは、セルの幅をこの範囲に収めた値。
  static const minRowHeight = 150.0;
  static const maxRowHeight = 220.0;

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        // 収まらない分は折り返す(行ごとに同じ列数。最後の行が少ないときは空きを置く)
        final legendAt = width < narrowWidth
            ? GraphLegendPosition.top
            : legendPosition;
        final side = legendAt == GraphLegendPosition.top
            ? 0.0
            : sideLegendWidth;
        final maxFit = shown.isEmpty
            ? 1
            : _fit(width, side).clamp(1, shown.length);
        final rowCount = shown.isEmpty ? 1 : (shown.length / maxFit).ceil();
        // 行ごとの数をそろえる(4 つなら 3 + 1 ではなく 2 + 2)
        final fit = shown.isEmpty ? 1 : (shown.length / rowCount).ceil();
        // 1 行の高さ = セルの幅(150〜220)。枠(幅の 1/3)で足りるときは枠は変わらず、足りないときだけ高くする
        final cell = ((width - 24 - side) / fit).clamp(
          minRowHeight,
          maxRowHeight,
        );
        return GraphFrame(
          title: title,
          legendPosition: legendAt,
          minWidth: minWidth,
          unavailableText: unavailableText,
          chartHeight: rowCount * cell,
          legend: [
            for (var i = 0; i < legendSource.length; i++)
              GraphLegendEntry(
                label: legendSource[i].label,
                color: graph.seriesColor(i),
              ),
          ],
          child: Column(
            children: [
              for (var r = 0; r < rowCount; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var c = 0; c < fit; c++)
                        Expanded(
                          child: r * fit + c < shown.length
                              ? _Panel(data: shown[r * fit + c], graph: graph)
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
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
