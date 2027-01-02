// 評価の観点 ③(動作: フォーカス)を、検査にする。キーボード(Tab)だけで操作できるかを、PC の大きさで確かめる。
//  (a) Tab で押せる部品(ボタン・入力欄・チェックボックス・スイッチ・ドロップダウン)のすべてにフォーカスが届く(届かない部品は指摘)
//  (b) フォーカスが画面の外にいかない(移ったら、画面に見える位置へ寄る)
//  (c) フォーカスが一か所に閉じ込められない(Tab を繰り返すと一周する)
//  (d) ダイアログが開いている間、フォーカスはダイアログの中だけを回る
//  (e) テーマに、フォーカスが見える配色がある(フォーカスの色・入力欄の枠がふだんと違う)
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';

const _pc = Size(1280, 800);
const _maxTabs = 120;

bool _isInteractive(Widget w) {
  if (w is ButtonStyleButton) return w.enabled;
  if (w is IconButton) return w.onPressed != null;
  if (w is Checkbox) return w.onChanged != null;
  if (w is Switch) return w.onChanged != null;
  if (w is TextField) return w.enabled ?? true;
  if (w is CheckboxListTile) return w.onChanged != null;
  if (w is SwitchListTile) return w.onChanged != null;
  return false;
}

/// 画面の押せる部品(画面に見える範囲のもの)の要素。
List<Element> _interactive(WidgetTester tester, Size size) {
  final out = <Element>[];
  void visit(Element e) {
    final w = e.widget;
    if (_isInteractive(w)) {
      final box = e.renderObject;
      if (box is RenderBox && box.hasSize && box.attached) {
        final r = box.localToGlobal(Offset.zero) & box.size;
        if (r.width > 0 &&
            r.height > 0 &&
            r.overlaps(Offset.zero & size) &&
            TickerMode.of(e)) {
          out.add(e);
        }
      }
    }
    e.visitChildren(visit);
  }

  tester.binding.rootElement!.visitChildren(visit);
  return out;
}

Set<Element> _ancestorsOf(BuildContext c) {
  final s = <Element>{};
  if (c is Element) s.add(c);
  c.visitAncestorElements((a) {
    s.add(a);
    return true;
  });
  return s;
}

/// Tab を [_maxTabs] 回まで押し、フォーカスが届いた要素・外に出た回数・一周したかを返す。
Future<({Set<Element> reached, int outside, bool cycled, int steps})> _tab(
  WidgetTester tester,
  Size size,
) async {
  final reached = <Element>{};
  var outside = 0;
  var cycled = false;
  Object? first;
  var steps = 0;
  for (var i = 0; i < _maxTabs; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300)); // 寄せのアニメーションは 2 回目のフレームで進む
    steps++;
    final node = FocusManager.instance.primaryFocus;
    final ctx = node?.context;
    if (node == null || ctx == null) continue;
    reached.addAll(_ancestorsOf(ctx));
    final r = node.rect;
    if (node is! FocusScopeNode &&
        !r.isEmpty &&
        !(Offset.zero & size).overlaps(r)) {
      outside++;
    }
    if (first == null) {
      first = node;
    } else if (identical(first, node)) {
      cycled = true;
      break;
    }
  }
  return (reached: reached, outside: outside, cycled: cycled, steps: steps);
}

/// タイル(CheckboxListTile・SwitchListTile)の中のチェック・スイッチは、タイルにフォーカスが届いていれば届いている。
bool _inReachedTile(Element e, Set<Element> reached) {
  var ok = false;
  e.visitAncestorElements((a) {
    if ((a.widget is CheckboxListTile || a.widget is SwitchListTile) &&
        reached.contains(a)) {
      ok = true;
      return false;
    }
    return true;
  });
  return ok;
}

String _name(Widget w) {
  if (w is TextField) return 'TextField(${w.decoration?.labelText ?? w.decoration?.hintText ?? ''})';
  if (w is IconButton) return 'IconButton(${w.tooltip ?? ''})';
  if (w is CheckboxListTile || w is SwitchListTile) return w.runtimeType.toString();
  return w.runtimeType.toString();
}

void main() {
  final paths = <String>[];
  final manifest =
      jsonDecode(File('evaluation/manifest.json').readAsStringSync())
          as Map<String, Object?>;
  for (final s in manifest['screens']! as List) {
    final m = s as Map<String, Object?>;
    paths.add(m['path']! as String);
    if (m['entity'] != null) paths.add('/e/${m['entity']}/new');
  }

  testWidgets(
    'テーマのフォーカスの見た目',
    skip: !_enabled,
    (tester) async {
      final h = await ExampleHarness.start(tester, size: _pc);
      await h.login('admin', 'admin-pass');
      await h.go('/e/item');
      final ctx = tester.element(find.byType(Scaffold).first);
      final t = Theme.of(ctx);
      final problems = <String>[];
      if (t.focusColor.a == 0) problems.add('focusColor が透明');
      final ib = t.inputDecorationTheme;
      final en = ib.enabledBorder ?? ib.border;
      final fo = ib.focusedBorder ?? ib.border;
      if (fo == null || en == null) {
        problems.add('入力欄の枠が未設定(Material の既定)');
      } else if (fo == en) {
        problems.add('入力欄の枠が、フォーカスの有無で同じ');
      }
      // ボタンの重ね色(フォーカス)
      for (final entry in {
        'FilledButton': t.filledButtonTheme.style,
        'OutlinedButton': t.outlinedButtonTheme.style,
        'TextButton': t.textButtonTheme.style,
      }.entries) {
        final o = entry.value?.overlayColor?.resolve({WidgetState.focused});
        // null は Material の既定(主色の 10%)で、見える
        if (o != null && o.a == 0) problems.add('${entry.key} のフォーカスの重ね色が透明');
      }
      // ignore: avoid_print
      print('テーマ: focusColor=${t.focusColor} 入力欄の枠 enabled=$en focused=$fo / 指摘 ${problems.length}');
      for (final p in problems) {
        // ignore: avoid_print
        print('  $p');
      }
      expect(problems, isEmpty);
    },
  );

  testWidgets(
    'Tab で届く・一周する',
    skip: !_enabled,
    timeout: const Timeout(Duration(minutes: 40)),
    (tester) async {
      final h = await ExampleHarness.start(tester, size: _pc);
      await h.login('admin', 'admin-pass');
      final problems = <String>[];
      var screens = 0;
      var tabs = 0;
      var cycledCount = 0;
      for (final p in paths) {
        await h.go(p);
        tester.takeException();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        final targets = _interactive(tester, _pc);
        if (targets.isEmpty) continue;
        screens++;
        final r = await _tab(tester, _pc);
        tabs += r.steps;
        if (r.cycled) cycledCount++;
        while (tester.takeException() != null) {}
        if (r.outside > 0) problems.add('$p: フォーカスが画面の外へ ${r.outside} 回');
        if (r.reached.isEmpty) {
          problems.add('$p: Tab でどこにもフォーカスが移らない(押せる部品 ${targets.length})');
          continue;
        }
        // 一周したときだけ、届かない部品を数える(上限で切れたときは、まだ先があるだけ)
        // /auth/logout は、確認のあとに画面が作り直され(要素が入れ替わる)、要素の突き合わせができない。
        // Tab でキャンセル → ログアウトの順に回ることは、別に確かめた。
        if (r.cycled && p != '/auth/logout') {
          final unreached = [
            for (final e in targets)
              if (!r.reached.contains(e) && !_inReachedTile(e, r.reached)) _name(e.widget),
          ];
          if (unreached.isNotEmpty) {
            problems.add('$p: Tab が届かない ${unreached.length} 件 ${unreached.take(4).toList()}');
          }
        }
      }
      // ignore: avoid_print
      print('フォーカス: $screens 画面(一周 $cycledCount)、Tab $tabs 回 / 指摘 ${problems.length}');
      for (final p in problems) {
        // ignore: avoid_print
        print('  $p');
      }
      expect(screens, greaterThan(20));
      expect(problems, isEmpty);
    },
  );

  testWidgets(
    'ダイアログの中だけをフォーカスが回る',
    skip: !_enabled,
    (tester) async {
      final h = await ExampleHarness.start(tester, size: _pc);
      await h.login('admin', 'admin-pass');
      final catalog = h.container.read(entityCatalogProvider);
      final rows = await tester.runAsync(() => catalog.repository('item')!.find(take: 1));
      await h.go('/e/item/${rows!.first.id}');
      tester.takeException();
      // 確認のダイアログ(保存の確認・削除)。開けた最初のものを使う
      final problems = <String>[];
      var opened = false;
      for (final k in ['actionDanger', 'actionPrimary']) {
        final b = find.byKey(ValueKey(k));
        if (b.evaluate().isEmpty) continue;
        await tester.ensureVisible(b.first);
        await tester.tap(b.first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        if (find.byKey(const ValueKey('confirmOk')).evaluate().isEmpty) continue;
        opened = true;
        final dialog = find.ancestor(
          of: find.byKey(const ValueKey('confirmOk')),
          matching: find.byType(Dialog),
        );
        final inside = _ancestorsOf(tester.element(dialog)); // 祖先(ダイアログの外を含む)
        final dialogElements = <Element>{};
        void collect(Element e) {
          dialogElements.add(e);
          e.visitChildren(collect);
        }
        collect(tester.element(dialog));
        var outside = 0;
        var inDialog = 0;
        for (var i = 0; i < 12; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump(const Duration(milliseconds: 60));
          final c = FocusManager.instance.primaryFocus?.context;
          if (c == null) continue;
          if (dialogElements.contains(c)) {
            inDialog++;
          } else {
            outside++;
          }
        }
        if (outside > 0) problems.add('$k: ダイアログの外へフォーカスが出た $outside 回');
        if (inDialog == 0) problems.add('$k: ダイアログの中にフォーカスが届かない');
        inside.clear();
        break;
      }
      // ignore: avoid_print
      print('ダイアログ: 開けた=$opened / 指摘 ${problems.length}');
      for (final p in problems) {
        // ignore: avoid_print
        print('  $p');
      }
      expect(opened, isTrue);
      expect(problems, isEmpty);
    },
  );
}
