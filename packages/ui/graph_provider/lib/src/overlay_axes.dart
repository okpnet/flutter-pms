import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'axis_scale.dart';
import 'graph_theme.dart';

/// 2 つのグラフ(棒と折れ線など、`fl_chart` が 1 つにできない組み合わせ)を重ねるときの、軸の共通の部品。
///
/// 重ねる 2 つは、同じ大きさの領域・同じ左右下の予約幅・同じ X の範囲にする。下のグラフが目盛りの文字を出し、
/// 上のグラフは同じ幅の空白を予約するだけにして、プロットの領域をそろえる。
class OverlayAxes {
  const OverlayAxes({
    this.leftReserved = 44,
    this.rightReserved = 44,
    this.bottomReserved = 22,
  });

  final double leftReserved;
  final double rightReserved;
  final double bottomReserved;

  static const _noTitle = AxisTitles(sideTitles: SideTitles(showTitles: false));

  Widget _blank(double v, TitleMeta meta) => const SizedBox.shrink();

  AxisTitles _value(
    GraphTheme graph,
    AxisScale scale,
    double reserved,
    String Function(double) format,
  ) => AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: reserved,
      interval: scale.interval,
      getTitlesWidget: (v, meta) => SideTitleWidget(
        meta: meta,
        space: 4,
        child: Text(format(v), style: graph.labelStyle),
      ),
    ),
  );

  AxisTitles _hidden(double reserved) => AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: reserved,
      getTitlesWidget: _blank,
    ),
  );

  /// 目盛りの文字を出す側([left] の軸・任意で [right] の軸・下の分類)。
  FlTitlesData visible(
    GraphTheme graph, {
    required AxisScale left,
    AxisScale? right,
    required List<String> categories,
    String Function(double)? leftFormat,
    String Function(double)? rightFormat,
  }) {
    final k = labelStep(categories.length);
    return FlTitlesData(
      topTitles: _noTitle,
      leftTitles: _value(
        graph,
        left,
        leftReserved,
        leftFormat ?? compactNumber,
      ),
      rightTitles: right == null
          ? _hidden(rightReserved)
          : _value(graph, right, rightReserved, rightFormat ?? compactNumber),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: bottomReserved,
          interval: 1,
          getTitlesWidget: (v, meta) {
            final i = v.round();
            if ((v - i).abs() > 0.01 ||
                i < 0 ||
                i >= categories.length ||
                i % k != 0) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 4,
              child: Text(categories[i], style: graph.labelStyle),
            );
          },
        ),
      ),
    );
  }

  /// 上に重ねるグラフ用。文字は出さず、同じ幅だけ予約する(右の軸は [rightScale] があるときだけ文字)。
  FlTitlesData overlay(
    GraphTheme graph, {
    AxisScale? rightScale,
    String Function(double)? rightFormat,
  }) => FlTitlesData(
    topTitles: _noTitle,
    leftTitles: _hidden(leftReserved),
    rightTitles: rightScale == null
        ? _hidden(rightReserved)
        : _value(
            graph,
            rightScale,
            rightReserved,
            rightFormat ?? compactNumber,
          ),
    bottomTitles: _hidden(bottomReserved),
  );

  /// 横軸の分類の文字を、何個おきに出すか(約 8 個まで)。
  static int labelStep(int count) => (count / 8).ceil().clamp(1, 1 << 20);

  /// 1 区切りの幅(論理ピクセル)。プロットの領域の幅 [width] から、左右の予約幅を除いて割る。
  double slotWidth(double width, int count) {
    final plot = width - leftReserved - rightReserved;
    return count <= 0 || plot <= 0 ? 0 : plot / count;
  }

  FlGridData grid(GraphTheme graph, AxisScale scale) => FlGridData(
    show: true,
    drawVerticalLine: false,
    horizontalInterval: scale.interval,
    getDrawingHorizontalLine: (_) =>
        FlLine(color: graph.gridColor, strokeWidth: graph.gridWidth),
  );

  FlBorderData axisBorder(GraphTheme graph) => FlBorderData(
    show: true,
    border: Border(
      bottom: BorderSide(color: graph.axisColor, width: graph.gridWidth),
    ),
  );
}

/// 折れ線の点(マーク)。中を面の色で抜いて、線の色で縁取る(重なっても見分けやすい)。
FlDotPainter markDot(
  GraphTheme graph,
  Color color,
  Color fill, {
  double? radius,
}) => FlDotCirclePainter(
  radius: radius ?? graph.pointRadius,
  color: fill,
  strokeWidth: graph.lineWidth,
  strokeColor: color,
);
