// 評価の観点 ①(状態のとおりか・見切れ)を、検査にする(段階 1)。
// 評価の対象(evaluation/manifest.json)の全画面を、3 つの大きさで開き、描画の溢れ・例外を集める。
//
// 通常の `flutter test` では実行しない(時間がかかるため)。実行: 環境変数 PMS_VIEWPOINTS=1。
//   PowerShell: $env:PMS_VIEWPOINTS='1'; flutter test test/viewpoints_test.dart --tags viewpoints
// 結果を evaluation/auto/<id>.json に書くには、PMS_VIEWPOINTS_WRITE=1 も入れる。
// 機械の結果は参考で、C / NC の判断(評価の記録)は利用者が決める。評価の記録には混ぜない。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

/// 開いても評価にならない画面(ログイン前・ログアウト・起動・エラーなど。ログアウトは開くとセッションが終わる)。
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

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

Map<String, Object?> _manifest() =>
    jsonDecode(File('evaluation/manifest.json').readAsStringSync())
        as Map<String, Object?>;

/// 例外の 1 行目(溢れの量など)。
String _firstLine(Object e) {
  final s = e.toString().trim();
  return s.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => s);
}

void main() {
  final screens = [
    for (final s in (_manifest()['screens']! as List).cast<Map<String, Object?>>())
      if (!_skipPaths.contains(s['path'])) s,
  ];

  for (final entry in _sizes.entries) {
    testWidgets(
      '見切れの総当たり(${entry.key} ${entry.value.width.toInt()}×${entry.value.height.toInt()})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final results = <String, Map<String, Object?>>{};
        for (final s in screens) {
          final id = s['id']! as String;
          final targets = <String, String>{
            'list': s['path']! as String,
            if (s['entity'] != null) 'new': '/e/${s['entity']}/new',
          };
          final found = <String, String>{};
          for (final t in targets.entries) {
            await h.go(t.value);
            final e = tester.takeException();
            if (e != null) found[t.key] = _firstLine(e);
            // 続けて出た例外は、まとめて捨てる(最初の 1 件で足りる)
            while (tester.takeException() != null) {}
          }
          results[id] = {'path': s['path'], 'findings': found};
        }
        if (_write) {
          for (final r in results.entries) {
            final f = File('evaluation/auto/${r.key}.json');
            final data = jsonDecode(f.existsSync() ? f.readAsStringSync() : '{}')
                as Map<String, Object?>;
            data['id'] = r.key;
            data['path'] = r.value['path'];
            (data['sizes'] ??= <String, Object?>{});
            (data['sizes']! as Map<String, Object?>)[entry.key] = {
              'width': entry.value.width,
              'height': entry.value.height,
              'findings': r.value['findings'],
            };
            f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
          }
        }
        final bad = {
          for (final r in results.entries)
            if ((r.value['findings']! as Map).isNotEmpty) r.key: r.value['findings'],
        };
        expect(bad, isEmpty, reason: '${bad.length} 画面で溢れ・例外\n${const JsonEncoder.withIndent('  ').convert(bad)}');
      },
    );
  }
}
