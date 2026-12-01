import 'package:flutter/material.dart';
import 'package:localized_values/localized_values.dart';

/// 固定ラベルの一覧([LabelCatalog])と言語を、下の画面へ渡す(注入する)。
///
/// 画面は文字を直接書かず、`context.label('キー')` で引く。一覧はアプリ・テスト・設定ファイルなど、外から差し込む
/// (別の言語・別の表現に差し替えても、画面は変わらない)。言語を省くと、アプリの言語([Localizations])に従う。
/// 一覧が無い(スコープが無い)ときは、キーをそのまま出す(画面が壊れない)。
class LabelScope extends InheritedWidget {
  const LabelScope({
    super.key,
    required this.catalog,
    this.language,
    required super.child,
  });

  final LabelCatalog catalog;

  /// 言語(`ja`・`en-US`)。null はアプリの言語に従う。
  final String? language;

  static LabelScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LabelScope>();

  /// いまの言語(スコープの指定 → アプリの言語 → `ja`)。
  static String languageOf(BuildContext context) {
    final scope = maybeOf(context);
    if (scope?.language != null) return scope!.language!;
    final locale = Localizations.maybeLocaleOf(context);
    return locale?.toLanguageTag() ?? 'ja';
  }

  @override
  bool updateShouldNotify(LabelScope old) =>
      old.catalog != catalog || old.language != language;
}

extension LabelContext on BuildContext {
  /// 固定ラベル。キーが無い・スコープが無いときは、キーそのもの。`{名前}` は [args] で置き換える。
  String label(String key, {Map<String, Object?> args = const {}}) {
    final scope = LabelScope.maybeOf(this);
    if (scope == null) return key;
    return scope.catalog.resolve(key, LabelScope.languageOf(this), args: args);
  }
}

/// 固定ラベルの文字(キーで引く)。
class LabelText extends StatelessWidget {
  const LabelText(
    this.labelKey, {
    super.key,
    this.args = const {},
    this.style,
    this.maxLines,
  });

  final String labelKey;
  final Map<String, Object?> args;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
    context.label(labelKey, args: args),
    style: style,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}
