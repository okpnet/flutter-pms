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
    this.minWidth = defaultMinWidth,
    this.unavailableText,
    this.chartHeight,
  });

  /// グラフに欲しい高さ(縦横が同じ形のグラフ用。例: レーダーの行数 × 1 つの高さ)。
  /// 幅の 1/3 の枠で足りるときは枠の高さは変わらず(幅の 1/3)、足りないときだけ、その分だけ高くする。

  /// 最小の幅(これより狭いときは、グラフの代わりに「表示できません」を出す)。
  final double minWidth;

  /// 「表示できません」の文字(ローカライズした文字を渡す。null は印だけ)。
  final String? unavailableText;

  final double? chartHeight;

  /// [minWidth] の標準。
  static const defaultMinWidth = 200.0;

  /// グラフ本体に残したい最小の高さ(表題・凡例・軸名を除いた残り)。これに満たないときも「表示できません」。
  static const minChartHeight = 48.0;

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

  /// 文字 1 行の高さ(固定の高さの行に使う)。
  static double _lineHeight(TextStyle s) =>
      (s.fontSize ?? 14) * (s.height ?? 1.2) + 1;

  static const _padding = EdgeInsets.fromLTRB(12, 8, 12, 8);

  @override
  Widget build(BuildContext context) {
    final graph = GraphTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final base = width * heightRatio;
        // 各行は固定の高さ(あふれない)。残りの高さがグラフの高さ
        final titleH = _lineHeight(graph.titleStyle);
        final labelH = _lineHeight(graph.labelStyle);
        final topLegend =
            legend.isNotEmpty && legendPosition == GraphLegendPosition.top;
        final sideLegend = legend.isNotEmpty && !topLegend;
        final names = _has(leftAxisName) || _has(rightAxisName);
        final chartH =
            base -
            _padding.vertical -
            titleH -
            (topLegend ? labelH + 2 : 0) -
            (names ? labelH : 0) -
            (_has(bottomAxisName) ? labelH : 0) -
            4;
        final tooSmall = width < minWidth || chartH < minChartHeight;
        // 折り返すときは、グラフ 1 行分の高さを足す(小さすぎるときは足さない)
        final want = chartHeight;
        final height = (tooSmall || want == null || want <= chartH)
            ? base
            : base + (want - chartH);
        return SizedBox(
          width: width,
          height: height,
          child: Card(
            key: const ValueKey('graphFrame'),
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: tooSmall
                ? _Unavailable(text: unavailableText, graph: graph)
                : Padding(
                    padding: _padding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: titleH,
                          child: Text(
                            title,
                            key: const ValueKey('graphTitle'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: graph.titleStyle,
                          ),
                        ),
                        if (topLegend) ...[
                          const SizedBox(height: 2),
                          SizedBox(
                            height: labelH,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final e in legend)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: _LegendItem(
                                        entry: e,
                                        graph: graph,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (names)
                          SizedBox(
                            height: labelH,
                            child: Row(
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
                          ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: sideLegend
                              ? Row(
                                  children: [
                                    if (legendPosition ==
                                        GraphLegendPosition.left)
                                      _sideLegend(graph),
                                    Expanded(child: child),
                                    if (legendPosition ==
                                        GraphLegendPosition.right)
                                      _sideLegend(graph),
                                  ],
                                )
                              : child,
                        ),
                        if (_has(bottomAxisName))
                          SizedBox(
                            height: labelH,
                            child: Text(
                              bottomAxisName!,
                              key: const ValueKey('graphBottomAxisName'),
                              textAlign: TextAlign.center,
                              style: graph.labelStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _sideLegend(GraphTheme graph) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in legend)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: _LegendItem(entry: e, graph: graph),
            ),
        ],
      ),
    ),
  );
}

/// 小さすぎて描けないときの表示(文字は呼び出し側が渡す)。どんな大きさでも、あふれずに収まる。
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.text, required this.graph});

  final String? text;
  final GraphTheme graph;

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const ValueKey('graphUnavailable'),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.visibility_off_outlined,
                size: 16,
                color: graph.labelColor,
              ),
              if (text != null && text!.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(text!, style: graph.labelStyle, maxLines: 1),
              ],
            ],
          ),
        ),
      ),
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
