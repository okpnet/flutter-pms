// 評価の観点 ③(エラーの通知。スナックバー)を、検査にする。
// 画面(台帳・編集)の上で、短い通知・長い通知(エラーの文)・操作つきの通知を出し、3 つの大きさ・ライト/ダークで、
//   (a) 通知が画面に収まる (b) 溢れの例外が出ない (c) 文字と背景のコントラストが 4.5 以上 (d) 操作なしは時間が経つと消え、操作つきは操作で閉じる
// を確かめる。通知の中身は、各画面が持つ(ここでは、画面の外の仕組みだけを見る)。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1。
@Tags(['viewpoints'])
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme_lib/theme_lib.dart' show themeManagerProvider;

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

const _paths = ['/e/item', '/e/item/new', '/dashboard', '/settings'];

const _messages = {
  'short': 'ダウンロードに失敗しました',
  'long':
      '保存できませんでした。入力した内容に誤りがあるか、同じコードがすでに登録されています。内容を確かめて、もう一度保存してください。(エラーコード OPR03)',
};

double _luminance(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _contrast(Color a, Color b) {
  final x = _luminance(a), y = _luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final entry in _sizes.entries) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'エラーの通知(${entry.key} ${mode.name})',
        skip: !_enabled,
        timeout: const Timeout(Duration(minutes: 10)),
        (tester) async {
          final h = await ExampleHarness.start(tester, size: entry.value);
          await h.login('admin', 'admin-pass');
          h.container.read(themeManagerProvider.notifier).setMode(mode);
          await tester.pump(const Duration(milliseconds: 300));
          final screen = (Offset.zero & entry.value).inflate(0.5);
          final problems = <String>[];
          for (final path in _paths) {
            await h.go(path);
            tester.takeException();
            for (final m in _messages.entries) {
              for (final withAction in [false, true]) {
                final ctx = tester.element(find.byType(Scaffold).first);
                final messenger = ScaffoldMessenger.of(ctx);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(m.value),
                    action: withAction
                        ? SnackBarAction(label: '再試行', onPressed: () {})
                        : null,
                  ),
                );
                await tester.pump();
                await tester.pump(const Duration(milliseconds: 500));
                final bar = find.byType(SnackBar);
                final tag = '$path ${m.key}${withAction ? '+操作' : ''}';
                if (bar.evaluate().isEmpty) {
                  problems.add('$tag: 通知が出ない');
                  continue;
                }
                final r = tester.getRect(bar.first);
                if (!screen.contains(r.topLeft) ||
                    !screen.contains(r.bottomRight)) {
                  problems.add('$tag: 画面からはみ出す $r');
                }
                final theme = Theme.of(tester.element(bar.first));
                final bg =
                    theme.snackBarTheme.backgroundColor ??
                    theme.colorScheme.inverseSurface;
                final fg =
                    theme.snackBarTheme.contentTextStyle?.color ??
                    theme.colorScheme.onInverseSurface;
                final ratio = _contrast(bg, fg);
                if (ratio < 4.5) {
                  problems.add(
                    '$tag: 文字のコントラストが低い(${ratio.toStringAsFixed(2)})',
                  );
                }
                if (tester.takeException() != null) {
                  problems.add('$tag: 例外');
                }
                // 操作が無ければ約 4 秒で消える。操作つきは、Flutter の既定で、利用者が操作するまで留まる(押すと閉じる)
                if (withAction) {
                  await tester.tap(find.text('再試行').first);
                } else {
                  await tester.pump(const Duration(seconds: 6));
                }
                // 閉じる動きは、次の描画から始まる。2 回進める
                await tester.pump(const Duration(milliseconds: 500));
                await tester.pump(const Duration(milliseconds: 500));
                if (find.byType(SnackBar).evaluate().isNotEmpty) {
                  problems.add('$tag: 消えない');
                  messenger.clearSnackBars();
                  await tester.pump(const Duration(milliseconds: 500));
                }
              }
            }
          }
          // ignore: avoid_print
          print('エラーの通知(${entry.key} ${mode.name}): 指摘 ${problems.length} 件');
          expect(problems, isEmpty, reason: problems.join('\n'));
        },
      );
    }
  }
}
