import 'package:flutter/material.dart';

import '../labels/label_scope.dart';
import '../view_model/view_model.dart';
import 'screen_design.dart';

/// 見出しつきの枠(テーマの余白・角丸・色)。見出しは固定ラベルのキーまたは文字。
class ScreenPanel extends StatelessWidget {
  const ScreenPanel({
    super.key,
    this.titleKey,
    this.title,
    this.actions = const [],
    this.padding,
    required this.child,
  });

  final String? titleKey;
  final String? title;

  /// 見出しの右に並べる操作。
  final List<Widget> actions;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final d = ScreenDesign.of(context);
    final heading = titleKey != null ? context.label(titleKey!) : title;
    // Material にして、中の ListTile などのインクが見えるようにする(DecoratedBox の色は、インクを隠す)
    return Material(
      color: d.surface,
      shape: RoundedRectangleBorder(
        borderRadius: d.borderRadius,
        side: BorderSide(color: d.line, width: d.borderWidth),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(d.gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (heading != null || actions.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: d.gap),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(heading ?? '', style: d.title),
                    ),
                    ...actions,
                  ],
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

/// [ViewAction] に結び付けたボタン。実行できないとき・実行中は押せない(固定ラベルのキーで文字を出す)。
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.action,
    required this.labelKey,
    this.icon,
    this.filled = false,
    this.tooltipKey,
  });

  final ViewAction action;
  final String labelKey;
  final IconData? icon;

  /// 主な操作(塗りのボタン)。
  final bool filled;
  final String? tooltipKey;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: action,
    builder: (context, _) {
      final label = Text(context.label(labelKey));
      final onPressed = action.canExecute ? action.execute : null;
      final button = filled
          ? (icon == null
                ? FilledButton(onPressed: onPressed, child: label)
                : FilledButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: label))
          : (icon == null
                ? OutlinedButton(onPressed: onPressed, child: label)
                : OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: label));
      return tooltipKey == null
          ? button
          : Tooltip(message: context.label(tooltipKey!), child: button);
    },
  );
}
