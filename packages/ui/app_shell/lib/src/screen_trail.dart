import 'package:flutter/widgets.dart';

import 'breadcrumbs.dart';

/// いまの画面が、メニューのどこにあるか(グループ・項目)。アプリの枠が、メニューの構造と開いているパスから決めて、
/// 本体([ScreenScaffold] の見出し)へ渡す。各画面は、パンくずの先頭(メニューのグループ)と項目を自分で持たない。
///
/// パターン: Context Object(画面の置かれた場所を、見出しの部品へ暗黙に渡す)
class ScreenTrail extends InheritedWidget {
  const ScreenTrail({super.key, this.group, this.item, required super.child});

  /// メニューのグループの名前(例: 「営業」)。
  final String? group;

  /// メニューの項目の名前(例: 「配送区分台帳」)。
  final String? item;

  static ScreenTrail? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScreenTrail>();

  @override
  bool updateShouldNotify(ScreenTrail oldWidget) =>
      group != oldWidget.group || item != oldWidget.item;
}

/// 見出しのパンくずを決める。
///
/// 先頭 = メニューのグループ([ScreenTrail.group]。無ければ [group])、続き = 画面の指定([explicit]。
/// 空のときはメニューの項目)。見出し([title])と同じ名前の項目・同じ名前の連続は出さない
/// (「配送区分台帳 ▶ 配送区分台帳」にしない)。
List<BreadcrumbItem> composeBreadcrumbs({
  required String title,
  required List<BreadcrumbItem> explicit,
  String? group,
  String? scopeGroup,
  String? scopeItem,
}) {
  final lead = (scopeGroup != null && scopeGroup.isNotEmpty) ? scopeGroup : group;
  final items = <BreadcrumbItem>[
    if (lead != null && lead.isNotEmpty) BreadcrumbItem(lead),
    if (explicit.isNotEmpty)
      ...explicit
    else if (scopeItem != null && scopeItem.isNotEmpty)
      BreadcrumbItem(scopeItem),
  ];
  final out = <BreadcrumbItem>[];
  for (final i in items) {
    if (i.label == title) continue;
    if (out.isNotEmpty && out.last.label == i.label) continue;
    out.add(i);
  }
  return out;
}
