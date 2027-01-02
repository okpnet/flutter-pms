import 'package:flutter/material.dart';

import 'menu_model.dart';

/// サイドバー。通常は項目名つき、[iconOnly] のときはアイコンだけ(グループは押すと項目を選ぶ)。
class SideBar extends StatelessWidget {
  const SideBar({
    super.key,
    required this.menu,
    this.iconOnly = false,
    this.header,
  });

  /// 通常の幅。
  static const double width = 248;

  /// アイコンだけのときの幅。
  static const double iconOnlyWidth = 72;

  final AppMenu menu;
  final bool iconOnly;

  /// 最上部に置く部品(ユーザーカードなど)。
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // サイドバーは 1 つのまとまりとして、上から順にフォーカスを回す(画面の位置で並べると、スクロールで内容の部品と入り混じる)
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: Material(
        color: scheme.surfaceContainerLow,
        child: SizedBox(
          width: iconOnly ? iconOnlyWidth : width,
          // 項目は少ないため、すべてを作る(ListView は画面の外を作らず、Tab でフォーカスが届かない項目ができる)
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?header,
                for (final item in menu.topItems) _item(context, item),
                for (final group in menu.groups)
                  iconOnly
                      ? _groupPopup(context, group)
                      : _group(context, group),
                for (final item in menu.bottomItems) _item(context, item),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, AppMenuItem item, {bool child = false}) {
    final scheme = Theme.of(context).colorScheme;
    if (iconOnly) {
      return Tooltip(
        message: item.label,
        child: IconButton(
          icon: Icon(item.icon ?? Icons.circle_outlined),
          color: item.selected ? scheme.primary : null,
          onPressed: item.onSelected,
        ),
      );
    }
    return _Reveal(
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.only(left: child ? 32 : 16, right: 8),
        leading: item.icon == null ? null : Icon(item.icon, size: 20),
        title: Text(item.label),
        selected: item.selected,
        selectedTileColor: scheme.secondaryContainer,
        onTap: item.onSelected,
      ),
    );
  }

  Widget _group(BuildContext context, AppMenuGroup group) => ExpansionTile(
    // 選択中の項目があるグループは開いておく
    key: PageStorageKey('group:${group.id}'),
    initiallyExpanded: group.hasSelected,
    leading: group.icon == null ? null : Icon(group.icon, size: 20),
    title: Text(group.label),
    dense: true,
    shape: const Border(),
    collapsedShape: const Border(),
    children: [for (final i in group.items) _item(context, i, child: true)],
  );

  Widget _groupPopup(BuildContext context, AppMenuGroup group) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<AppMenuItem>(
      tooltip: group.label,
      position: PopupMenuPosition.under,
      onSelected: (i) => i.onSelected(),
      itemBuilder: (context) => [
        for (final i in group.items)
          PopupMenuItem(value: i, child: Text(i.label)),
      ],
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Icon(
          group.icon ?? Icons.folder_outlined,
          color: group.hasSelected ? scheme.primary : null,
        ),
      ),
    );
  }
}

/// キーボード(Tab)でフォーカスが入った項目を、サイドバーの見える範囲へ寄せる(Decorator)。
/// 一周して先頭へ戻るとき、Flutter の標準の寄せは、上へ隠れた項目を見える範囲へ寄せないため。
class _Reveal extends StatelessWidget {
  const _Reveal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (has) {
      if (!has) return;
      // 標準の寄せのあと(次のフレーム)に、見える範囲の外なら寄せる
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 100),
          alignment: 0.1,
          alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        );
      });
      WidgetsBinding.instance.scheduleFrame();
    },
    child: child,
  );
}
