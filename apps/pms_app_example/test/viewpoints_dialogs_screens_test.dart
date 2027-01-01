// 評価の観点 ③(ダイアログ)を、実体の画面以外(専用の画面)にも検査する(段階 3 の続き)。
// 専用の画面を開き、画面にあるボタンを 1 つずつ押して(押すたびに開き直す)、ダイアログが開いたら、
//   (a) ダイアログと中のボタンが画面に収まる (b) 溢れの例外が出ない (c) 閉じられる(Esc)
// を確かめる。ダイアログが開かないボタン(画面の中の操作・遷移)は対象外。ログアウトなど、セッションを終わらせるボタンは押さない。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 結果は evaluation/auto/<id>.json の dialogsOpen。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

const _skipPaths = {
  '/boot',
  '/error',
  '/access-denied',
  '/unavailable',
  '/maintenance',
  '/backstage',
  '/auth/login',
  '/auth/logout',
  '/auth/register',
  '/auth/forgot',
  '/auth/forgot/code',
  '/auth/forgot/reset',
};

/// ボタンを押さない画面(カメラのプラグイン mobile_scanner が、テストの環境に無く、押すと例外になる)。
const _skipButtonScreens = {'/barcode'};

/// 押さない(セッションを終わらせる・画面の外へ出る)ボタンの文字。
final _avoid = RegExp(r'ログアウト|Logout|Sign out|セッションを切る');

final _buttons = find.byWidgetPredicate(
  (w) => w is ButtonStyleButton && w.onPressed != null,
);

void main() {
  final screens = [
    for (final s
        in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
                as Map<String, Object?>)['screens']!
            as List)
      if ((s as Map<String, Object?>)['entity'] == null &&
          !_skipPaths.contains(s['path']))
        s as Map<String, Object?>,
  ];

  for (final entry in _sizes.entries) {
    testWidgets(
      '専用の画面のダイアログ(${entry.key} ${entry.value.width.toInt()}×${entry.value.height.toInt()})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final screen = Offset.zero & entry.value;
        bool inside(Rect r) =>
            screen.inflate(0.5).contains(r.topLeft) &&
            screen.inflate(0.5).contains(r.bottomRight);
        final results = <String, Map<String, Object?>>{};
        var opened = 0;
        for (final s in screens) {
          final id = s['id']! as String;
          final path = s['path']! as String;
          await h.go(path);
          tester.takeException();
          final count = _skipButtonScreens.contains(path)
              ? 0
              : _buttons.evaluate().length;
          final problems = <String>{};
          var dialogs = 0;
          for (var i = 0; i < count; i++) {
            await h.go(path);
            tester.takeException();
            final all = _buttons.evaluate().toList();
            if (i >= all.length) break;
            final target = find.byWidget(all[i].widget);
            final text = tester
                .widgetList<Text>(
                  find.descendant(of: target, matching: find.byType(Text)),
                )
                .map((t) => t.data ?? '')
                .join();
            if (_avoid.hasMatch(text)) continue;
            await tester.ensureVisible(target);
            await tester.tap(target, warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 400));
            // 押した先が別の画面になったなら、ダイアログではない
            final dialog = find.byType(Dialog);
            if (dialog.evaluate().isNotEmpty) {
              dialogs++;
              opened++;
              if (!inside(tester.getRect(dialog.last))) {
                problems.add('ダイアログが画面からはみ出す($text)');
              }
              final inner = find.descendant(
                of: dialog.last,
                matching: find.byType(ButtonStyleButton),
              );
              for (final b in inner.evaluate()) {
                if (!inside(tester.getRect(find.byWidget(b.widget)))) {
                  problems.add('ダイアログのボタンが画面からはみ出す($text)');
                }
              }
              await tester.sendKeyEvent(LogicalKeyboardKey.escape);
              await tester.pump(const Duration(milliseconds: 400));
              if (find.byType(Dialog).evaluate().isNotEmpty) {
                // Esc で閉じないダイアログ(確認の「取り消し」などで閉じられるか)
                final cancel = find.byKey(const ValueKey('confirmCancel'));
                if (cancel.evaluate().isNotEmpty) {
                  await tester.tap(cancel.first, warnIfMissed: false);
                  await tester.pump(const Duration(milliseconds: 400));
                }
                if (find.byType(Dialog).evaluate().isNotEmpty) {
                  problems.add('ダイアログが閉じられない($text)');
                }
              }
            }
            if (tester.takeException() != null) problems.add('例外($text)');
            while (tester.takeException() != null) {}
          }
          results[id] = {
            'path': path,
            'buttons': count,
            'dialogs': dialogs,
            'problems': problems.toList()..sort(),
          };
        }
        if (_write) {
          for (final r in results.entries) {
            final f = File('evaluation/auto/${r.key}.json');
            final data =
                jsonDecode(f.existsSync() ? f.readAsStringSync() : '{}')
                    as Map<String, Object?>;
            data['id'] = r.key;
            data['path'] = r.value['path'];
            final m =
                (data['dialogsOpen'] ??= <String, Object?>{})
                    as Map<String, Object?>;
            m[entry.key] = {
              'buttons': r.value['buttons'],
              'dialogs': r.value['dialogs'],
              'problems': r.value['problems'],
            };
            f.writeAsStringSync(
              const JsonEncoder.withIndent('  ').convert(data),
            );
          }
        }
        final bad = {
          for (final r in results.entries)
            if ((r.value['problems']! as List).isNotEmpty)
              r.key: r.value['problems'],
        };
        // ignore: avoid_print
        print(
          '専用の画面のダイアログ: 指摘 ${bad.length} / ${results.length} 画面(開いたダイアログ $opened 件)',
        );
        expect(
          bad,
          isEmpty,
          reason: const JsonEncoder.withIndent('  ').convert(bad),
        );
      },
    );
  }
}
