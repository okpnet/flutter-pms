import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// グラフの見た目。`ThemeData.extensions` に入れて差し替える。
///
/// このライブラリは `theme_lib` を知らない。テーマの側(`theme_lib` またはアプリ)が、テーマの色・形から
/// この値を作って `ThemeData.extensions` に入れる(依存の注入。`LoadingTheme` と同じ)。入れなければ、
/// 現在の `ColorScheme` から作った既定([GraphTheme.fromScheme])になる。
///
/// 線・棒の太さ、系列(区分)の色など、`ColorScheme` に収まらない値をここで持つ。
/// 区分の色は色だけで伝えない(凡例・数値・ラベルを併記する)。
///
/// パターン: Strategy(見た目の決め方を、テーマの側が差し替える)
@immutable
class GraphTheme extends ThemeExtension<GraphTheme> {
  const GraphTheme({
    required this.palette,
    required this.axisColor,
    required this.gridColor,
    required this.labelColor,
    required this.titleStyle,
    required this.labelStyle,
    this.barWidth = 14,
    this.barRadius = 0,
    this.lineWidth = 2.5,
    this.pointRadius = 2,
    this.whiskerWidth = 1.5,
    this.boxBorderWidth = 1.5,
    this.gridWidth = 1,
    this.radarFillOpacity = 0.18,
    this.radarBorderWidth = 2,
    this.ringCount = 4,
  });

  /// 現在の [ColorScheme] から作る。先頭は主色(primary)。続く系列は、主色の色相をずらした色
  /// (彩度・明るさは、区分の色を見分けやすいように、明るさ(ライト/ダーク)に合わせてそろえる)。
  /// `secondary`・`tertiary` は、テーマによっては灰色に近く区分の色にならないため使わない。
  /// 系列は [palette] を順に使い、足りなければ繰り返す。
  factory GraphTheme.fromScheme(ColorScheme scheme, TextTheme text) {
    final dark = scheme.brightness == Brightness.dark;
    final base = HSLColor.fromColor(scheme.primary);
    Color shift(double degrees) => HSLColor.fromAHSL(
      1,
      (base.hue + degrees) % 360,
      base.saturation.clamp(0.5, 0.8),
      dark ? 0.62 : 0.42,
    ).toColor();

    return GraphTheme(
      palette: [
        scheme.primary,
        shift(150),
        shift(40),
        shift(210),
        shift(290),
        shift(90),
      ],
      axisColor: scheme.outline,
      gridColor: scheme.outlineVariant,
      labelColor: scheme.onSurfaceVariant,
      titleStyle: (text.titleMedium ?? const TextStyle()).copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
      labelStyle: (text.labelSmall ?? const TextStyle()).copyWith(
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  /// 現在のテーマの [GraphTheme]。登録が無ければ [ColorScheme] から作る。
  static GraphTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<GraphTheme>() ??
        GraphTheme.fromScheme(theme.colorScheme, theme.textTheme);
  }

  /// 系列(区分)の色。2 つ以上。
  final List<Color> palette;

  /// 軸の線の色。
  final Color axisColor;

  /// 目盛りの罫線の色。
  final Color gridColor;

  /// 軸の文字・凡例の文字の色。
  final Color labelColor;

  /// グラフの表題の文字の様式。
  final TextStyle titleStyle;

  /// 軸・凡例の文字の様式。
  final TextStyle labelStyle;

  /// 棒の太さ(論理ピクセル)。
  final double barWidth;

  /// 棒の上の角丸(標準は 0 = 角はシャープ)。
  final double barRadius;

  /// 折れ線の太さ。
  final double lineWidth;

  /// 折れ線の点(マーク)の半径。
  final double pointRadius;

  /// 箱ひげの、ひげ・中央値の線の太さ。
  final double whiskerWidth;

  /// 箱の枠の太さ。
  final double boxBorderWidth;

  /// 目盛りの罫線の太さ。
  final double gridWidth;

  /// レーダーの塗りの濃さ(0〜1)。
  final double radarFillOpacity;

  /// レーダーの線の太さ。
  final double radarBorderWidth;

  /// レーダーの同心の目盛りの数。
  final int ringCount;

  /// [index] 番目の系列の色(足りなければ繰り返す)。
  Color seriesColor(int index) => palette[index % palette.length];

  @override
  GraphTheme copyWith({
    List<Color>? palette,
    Color? axisColor,
    Color? gridColor,
    Color? labelColor,
    TextStyle? titleStyle,
    TextStyle? labelStyle,
    double? barWidth,
    double? barRadius,
    double? lineWidth,
    double? pointRadius,
    double? whiskerWidth,
    double? boxBorderWidth,
    double? gridWidth,
    double? radarFillOpacity,
    double? radarBorderWidth,
    int? ringCount,
  }) => GraphTheme(
    palette: palette ?? this.palette,
    axisColor: axisColor ?? this.axisColor,
    gridColor: gridColor ?? this.gridColor,
    labelColor: labelColor ?? this.labelColor,
    titleStyle: titleStyle ?? this.titleStyle,
    labelStyle: labelStyle ?? this.labelStyle,
    barWidth: barWidth ?? this.barWidth,
    barRadius: barRadius ?? this.barRadius,
    lineWidth: lineWidth ?? this.lineWidth,
    pointRadius: pointRadius ?? this.pointRadius,
    whiskerWidth: whiskerWidth ?? this.whiskerWidth,
    boxBorderWidth: boxBorderWidth ?? this.boxBorderWidth,
    gridWidth: gridWidth ?? this.gridWidth,
    radarFillOpacity: radarFillOpacity ?? this.radarFillOpacity,
    radarBorderWidth: radarBorderWidth ?? this.radarBorderWidth,
    ringCount: ringCount ?? this.ringCount,
  );

  @override
  GraphTheme lerp(ThemeExtension<GraphTheme>? other, double t) {
    if (other is! GraphTheme) return this;
    final count = palette.length < other.palette.length
        ? palette.length
        : other.palette.length;
    return GraphTheme(
      palette: [
        for (var i = 0; i < count; i++)
          Color.lerp(palette[i], other.palette[i], t)!,
      ],
      axisColor: Color.lerp(axisColor, other.axisColor, t)!,
      gridColor: Color.lerp(gridColor, other.gridColor, t)!,
      labelColor: Color.lerp(labelColor, other.labelColor, t)!,
      titleStyle: TextStyle.lerp(titleStyle, other.titleStyle, t)!,
      labelStyle: TextStyle.lerp(labelStyle, other.labelStyle, t)!,
      barWidth: lerpDouble(barWidth, other.barWidth, t)!,
      barRadius: lerpDouble(barRadius, other.barRadius, t)!,
      lineWidth: lerpDouble(lineWidth, other.lineWidth, t)!,
      pointRadius: lerpDouble(pointRadius, other.pointRadius, t)!,
      whiskerWidth: lerpDouble(whiskerWidth, other.whiskerWidth, t)!,
      boxBorderWidth: lerpDouble(boxBorderWidth, other.boxBorderWidth, t)!,
      gridWidth: lerpDouble(gridWidth, other.gridWidth, t)!,
      radarFillOpacity: lerpDouble(
        radarFillOpacity,
        other.radarFillOpacity,
        t,
      )!,
      radarBorderWidth: lerpDouble(
        radarBorderWidth,
        other.radarBorderWidth,
        t,
      )!,
      ringCount: t < 0.5 ? ringCount : other.ringCount,
    );
  }
}
