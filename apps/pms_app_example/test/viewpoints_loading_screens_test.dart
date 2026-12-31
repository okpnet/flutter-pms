// 評価の観点 ③(ローディング)を、実体の画面以外(専用の画面)にも検査する(段階 3 の続き)。
// 専用の画面は、取得元がそれぞれ違い、待たせる代役を差し込めない。そこで、画面を開いた直後から数秒のあいだ、
// 1 フレームずつ進めながら、出ている読み込みの円・バーを調べる。
//   (a) loadux_lib 以外の円・バーが無い (b) 画面に収まる (c) 数秒たっても読み込み中のまま(止まったまま)ではない
// 読み込みが一瞬で終わる画面は、何も出ないため指摘にならない(出たときだけ調べる)。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 機械の結果は参考で、C / NC の判断は利用者が決める。結果は evaluation/auto/<id>.json の loadingOpen。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/material.dart';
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

/// 開いても評価にならない画面(viewpoints_test.dart と同じ)。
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

int _count(Finder f) => f.evaluate().length;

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
      '専用の画面の読み込み中(${entry.key} ${entry.value.width.toInt()}×${entry.value.height.toInt()})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final screen = Offset.zero & entry.value;
        final results = <String, Map<String, Object?>>{};
        for (final s in screens) {
          final id = s['id']! as String;
          final problems = <String>{};
          var seen = false;
          h.router.go(s['path']! as String);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          // 開いた直後から 6 秒、100 ミリ秒ずつ進めて、出ている円・バーを調べる
          for (var i = 0; i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 100));
            final circles = find.byType(CircularProgressIndicator);
            final bars = find.byType(LinearProgressIndicator);
            final raw = _count(circles) + _count(bars);
            if (raw == 0) continue;
            seen = true;
            final ours =
                _count(find.byType(LoadingIndicator)) +
                _count(find.byType(LoadingBar));
            if (raw > ours) problems.add('loadux_lib 以外の円・バーがある');
            for (final f in [circles, bars]) {
              for (final e in f.evaluate()) {
                final r = tester.getRect(find.byWidget(e.widget));
                if (!screen.inflate(0.5).contains(r.topLeft) ||
                    !screen.inflate(0.5).contains(r.bottomRight)) {
                  problems.add('画面からはみ出す');
                }
              }
            }
          }
          if (_count(find.byType(CircularProgressIndicator)) +
                  _count(find.byType(LinearProgressIndicator)) >
              0) {
            problems.add('6 秒たっても読み込み中のまま');
          }
          if (tester.takeException() != null) problems.add('例外');
          while (tester.takeException() != null) {}
          results[id] = {
            'path': s['path'],
            'seenLoading': seen,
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
                (data['loadingOpen'] ??= <String, Object?>{})
                    as Map<String, Object?>;
            m[entry.key] = {
              'seenLoading': r.value['seenLoading'],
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
        final seenCount = results.values
            .where((r) => r['seenLoading'] == true)
            .length;
        // ignore: avoid_print
        print(
          '専用の画面の読み込み中: 指摘 ${bad.length} / ${results.length} 画面(読み込み中を観測 $seenCount 画面)',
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
