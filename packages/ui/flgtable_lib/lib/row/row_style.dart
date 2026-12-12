import 'package:flutter/material.dart';

/// 行の書式の規則。行のオブジェクトが [when] を満たすとき、その行に書式を当てる(列の値で行の見た目を変える)。
///
/// 例: キャンセル済みの行をグレーアウトする。規則は先に書いたものから順に調べ、最初に合ったものを使う。
/// パターン: Strategy(行の判定と見た目を規則として差し替える)
class RowStyleRule<T> {
  const RowStyleRule({
    required this.when,
    this.opacity = 0.45,
    this.background,
  });

  /// 行がこの規則に当てはまるか。
  final bool Function(T item) when;

  /// 行全体の不透明度(1 未満でグレーアウト)。標準は 0.45。
  final double opacity;

  /// 行の背景色。null は変えない。
  final Color? background;
}
