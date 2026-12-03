import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'graph_data.dart';
import 'graph_frame.dart';
import 'graph_theme.dart';

/// レーダーチャート(担当者の力量など)。系列は [GraphTheme.palette] の順に色を付け、凡例を併記する。
class RadarGraph extends StatelessWidget {
  const RadarGraph({super.key, required this.title, required this.data});

  final String title;
  final RadarData data;

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    return GraphFrame(
      title: title,
      legend: [
        for (var i = 0; i < data.series.length; i++)
          GraphLegendEntry(label: data.series[i].label, color: graph.seriesColor(i)),
      ],
      child: RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          tickCount: graph.ringCount,
          ticksTextStyle: graph.labelStyle.copyWith(color: Colors.transparent),
          tickBorderData: BorderSide(color: graph.gridColor, width: graph.gridWidth),
          gridBorderData: BorderSide(color: graph.gridColor, width: graph.gridWidth),
          radarBorderData: BorderSide(color: graph.axisColor, width: graph.gridWidth),
          titleTextStyle: graph.labelStyle,
          titlePositionPercentageOffset: 0.12,
          getTitle: (index, angle) => RadarChartTitle(text: data.axes[index]),
          dataSets: [
            for (var i = 0; i < data.series.length; i++)
              RadarDataSet(
                fillColor: graph.seriesColor(i).withValues(alpha: graph.radarFillOpacity),
                borderColor: graph.seriesColor(i),
                borderWidth: graph.radarBorderWidth,
                entryRadius: graph.pointRadius * 0.6,
                dataEntries: [for (final v in data.series[i].values) RadarEntry(value: v)],
              ),
          ],
        ),
      ),
    );
  }
}
