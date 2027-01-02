// 評価の観点 ③(ローディング)を、専用の画面のボタンを押した直後にも検査する(段階 3 の続き)。
// 専用の画面のボタンを 1 つずつ押し(押すたびに開き直す)、押した直後から 1 秒、100 ミリ秒ずつ進めて、
// 出た円・バーが loadux_lib の部品で、画面に収まることを確かめる。取得元は待たせられないため、出たときだけ調べる。
// ダイアログの検査(viewpoints_dialogs_screens_test.dart)とは、進め方が違うため分けている。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 結果は evaluation/auto/<id>.json の tapLoading。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadux_lib/loadux_lib.dart';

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

/// カメラのプラグインが、テストの環境に無く、押すと例外になる。
const _skipButtonScreens = {'/barcode'};

final _avoid = RegExp(r'ログアウト|Logout|Sign out|セッションを切る');

final _buttons = find.byWidgetPredicate(
  (w) => w is ButtonStyleButton && w.onPressed != null,
);

int _count(Finder f) => f.evaluate().length;

void main() {
  final screens = [
    for (final s
        in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
                as Map<String, Object?>)['screens']!
            as List)
      if ((s as Map<String, Object?>)['entity'] == null &&
          !_skipPaths.contains(s['path']))
        s,
  ];

  for (final entry in _sizes.entries) {
    testWidgets(
      '専用の画面のボタンを押した直後の読み込み中(${entry.key})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        // 印刷のプラグイン(printing)は、テストの環境に無い。呼び出しに null を返す代役にする
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('net.nfet.printing'),
          (call) async =>
              call.method == 'printingInfo' ? <String, Object?>{} : null,
        );
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final screen = (Offset.zero & entry.value).inflate(0.5);
        final results = <String, Map<String, Object?>>{};
        var seenTotal = 0;
        for (final s in screens) {
          final id = s['id']! as String;
          final path = s['path']! as String;
          await h.go(path);
          tester.takeException();
          final count = _skipButtonScreens.contains(path)
              ? 0
              : _count(_buttons);
          final problems = <String>{};
          var seen = 0;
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
            for (var k = 0; k < 10; k++) {
              await tester.pump(const Duration(milliseconds: 100));
              final circles = find.byType(CircularProgressIndicator);
              final bars = find.byType(LinearProgressIndicator);
              final raw = _count(circles) + _count(bars);
              if (raw == 0) continue;
              seen++;
              final ours =
                  _count(find.byType(LoadingIndicator)) +
                  _count(find.byType(LoadingBar));
              if (raw > ours) {
                problems.add('loadux_lib 以外の円・バーがある($text)');
              }
              for (final f in [circles, bars]) {
                for (final e in f.evaluate()) {
                  final r = tester.getRect(find.byWidget(e.widget));
                  if (!screen.contains(r.topLeft) ||
                      !screen.contains(r.bottomRight)) {
                    problems.add('画面からはみ出す($text)');
                  }
                }
              }
            }
            tester.takeException();
            while (tester.takeException() != null) {}
          }
          seenTotal += seen;
          results[id] = {
            'path': path,
            'buttons': count,
            'seen': seen,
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
            (data['tapLoading'] ??= <String, Object?>{}) as Map<String, Object?>
              ..[entry.key] = {
                'buttons': r.value['buttons'],
                'seen': r.value['seen'],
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
          '専用の画面のボタン直後の読み込み中: 指摘 ${bad.length} / ${results.length} 画面(観測 $seenTotal 回)',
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
