import 'package:flutter/material.dart';
import 'package:theme_lib/theme_lib.dart' show AppColors, BorderField, SpaceField;

/// 画面のデザイン(余白・角丸・色・文字)。テーマ([ThemeData] と `theme_lib` の拡張)から作る値オブジェクト。
///
/// View は色・余白の値を直接書かず、これを使う(テーマを変えると、すべての画面が揃って変わる)。
/// `theme_lib` の拡張が無いテーマ(テストなど)でも、[ColorScheme] から既定の値で作る。
@immutable
class ScreenDesign {
  const ScreenDesign({
    required this.spacing,
    required this.radius,
    required this.borderWidth,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.danger,
    required this.ink,
    required this.title,
    required this.body,
    required this.caption,
  });

  factory ScreenDesign.of(BuildContext context) =>
      ScreenDesign.fromTheme(Theme.of(context));

  factory ScreenDesign.fromTheme(ThemeData theme) {
    final scheme = theme.colorScheme;
    final space = theme.extension<SpaceField>();
    final border = theme.extension<BorderField>();
    final colors = theme.extension<AppColors>();
    final text = theme.textTheme;
    return ScreenDesign(
      spacing: space?.spacing ?? 4,
      radius: border?.radius ?? 8,
      borderWidth: border?.borderWidth ?? 1,
      surface: scheme.surface,
      surfaceAlt: colors?.surface2 ?? scheme.surfaceContainerHighest,
      line: colors?.line ?? scheme.outlineVariant,
      muted: colors?.muted ?? scheme.onSurfaceVariant,
      accent: scheme.primary,
      onAccent: scheme.onPrimary,
      accentSoft: colors?.accentSoft ?? scheme.primaryContainer,
      danger: scheme.error,
      ink: scheme.onSurface,
      title: text.titleMedium ?? const TextStyle(fontSize: 16),
      body: text.bodyMedium ?? const TextStyle(fontSize: 14),
      caption: text.bodySmall ?? const TextStyle(fontSize: 12),
    );
  }

  /// 余白の基準(`SpaceField.spacing`)。
  final double spacing;

  /// 小さい余白(基準 × 1)・標準(× 2)・大きい(× 4)。
  double get gapS => spacing;
  double get gap => spacing * 2;
  double get gapL => spacing * 4;

  final double radius;
  final double borderWidth;
  final Color surface;
  final Color surfaceAlt;
  final Color line;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color danger;
  final Color ink;
  final TextStyle title;
  final TextStyle body;
  final TextStyle caption;

  BorderRadius get borderRadius => BorderRadius.circular(radius);

  /// 枠線(角丸つき)。
  BoxDecoration panelDecoration({Color? color}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: borderRadius,
    border: Border.all(color: line, width: borderWidth),
  );
}
