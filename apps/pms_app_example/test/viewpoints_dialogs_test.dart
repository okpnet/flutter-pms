// 評価の観点 ③(ダイアログ)を、画面内の操作で開くものまで検査する(段階 3 の続き)。
// 実体の編集画面で開く確認のダイアログ(削除の確認・実行の確認(confirmSave))を、3 つの大きさで開き、
//   (a) ダイアログが画面に収まる (b) 「実行」「取り消し」のボタンが画面に収まる (c) 例外(溢れ)が出ない
// (d) 取り消しで閉じる(止まらない)
// を確かめる。既存の行が無い実体は、削除の確認を開けない(対象外)。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 結果は evaluation/auto/<id>.json の dialogs。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

/// 開いているダイアログの検査。問題の文(無ければ空)。閉じるところまで行う。
Future<List<String>> _checkDialog(WidgetTester tester, Size size) async {
  final out = <String>[];
  final screen = Offset.zero & size;
  bool inside(Rect r) =>
      screen.inflate(0.5).contains(r.topLeft) &&
      screen.inflate(0.5).contains(r.bottomRight);
  final dialog = find.byType(AlertDialog);
  if (dialog.evaluate().isEmpty) return ['ダイアログが開かない'];
  if (!inside(tester.getRect(dialog.first))) out.add('ダイアログが画面からはみ出す');
  for (final k in ['confirmOk', 'confirmCancel']) {
    final f = find.byKey(ValueKey(k));
    if (f.evaluate().isEmpty) {
      out.add('ボタン $k が無い');
    } else if (!inside(tester.getRect(f.first))) {
      out.add('ボタン $k が画面からはみ出す');
    }
  }
  if (tester.takeException() != null) out.add('例外');
  while (tester.takeException() != null) {}
  final cancel = find.byKey(const ValueKey('confirmCancel'));
  if (cancel.evaluate().isNotEmpty) {
    await tester.tap(cancel.first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
    if (find.byType(AlertDialog).evaluate().isNotEmpty) out.add('取り消しで閉じない');
  }
  return out;
}

void main() {
  final screens = [
    for (final s
        in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
                as Map<String, Object?>)['screens']!
            as List)
      if ((s as Map<String, Object?>)['entity'] != null) s,
  ];

  for (final entry in _sizes.entries) {
    testWidgets(
      '画面内のダイアログ(${entry.key} ${entry.value.width.toInt()}×${entry.value.height.toInt()})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final catalog = h.container.read(entityCatalogProvider);
        final results = <String, Map<String, Object?>>{};
        var opened = 0;
        for (final s in screens) {
          final id = s['id']! as String;
          final key = s['entity']! as String;
          final repo = catalog.repository(key);
          if (repo == null) continue;
          final found = <String, Object?>{};

          // 削除の確認
          final rows = await tester.runAsync(() => repo.find(take: 1));
          if (rows != null && rows.isNotEmpty) {
            await h.go('/e/$key/${rows.first.id}');
            tester.takeException();
            final danger = find.byKey(const ValueKey('actionDanger'));
            if (danger.evaluate().isNotEmpty) {
              await tester.ensureVisible(danger.first);
              await tester.tap(danger.first, warnIfMissed: false);
              await tester.pump(const Duration(milliseconds: 400));
              opened++;
              found['delete'] = await _checkDialog(tester, entry.value);
            }
          }

          // 実行の確認(confirmSave の実体)
          if (repo.definition.confirmSave) {
            await h.go('/e/$key/new');
            tester.takeException();
            final primary = find.byKey(const ValueKey('actionPrimary'));
            if (primary.evaluate().isNotEmpty) {
              await tester.ensureVisible(primary.first);
              await tester.tap(primary.first, warnIfMissed: false);
              await tester.pump(const Duration(milliseconds: 400));
              if (find.byType(AlertDialog).evaluate().isNotEmpty) {
                opened++;
                found['confirmSave'] = await _checkDialog(tester, entry.value);
              }
            }
          }
          while (tester.takeException() != null) {}
          results[id] = {'path': s['path'], 'findings': found};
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
                (data['dialogs'] ??= <String, Object?>{})
                    as Map<String, Object?>;
            m[entry.key] = r.value['findings'];
            f.writeAsStringSync(
              const JsonEncoder.withIndent('  ').convert(data),
            );
          }
        }
        final bad = {
          for (final r in results.entries)
            if ((r.value['findings']! as Map).values.any(
              (v) => (v! as List).isNotEmpty,
            ))
              r.key: r.value['findings'],
        };
        // ignore: avoid_print
        print(
          '画面内のダイアログ: 指摘 ${bad.length} / ${results.length} 画面(開いたダイアログ $opened 件)',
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
