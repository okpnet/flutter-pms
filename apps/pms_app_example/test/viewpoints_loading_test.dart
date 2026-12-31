// 評価の観点 ③(ローディング・ダイアログ)を、検査にする(段階 3)。
// (1) 実体の画面(台帳・新規の編集)の取得元を、解放するまで返さない代役で包み、読み込み中の状態を作る。
//     読み込み中に、ローディングの部品(loadux_lib の LoadingIndicator / LoadingBar)が出ていて、
//     (a) 画面の内側に収まる (b) アニメーションが動いている (c) 直接の円・バー(別の部品)が混ざらない
//     を確かめ、解放したあと、読み込み中の表示が消える(止まったままにならない)ことも確かめる。
// (2) 確認のダイアログ(showConfirmDialog)を 3 つの大きさで開き、ボタンが画面内に収まることを確かめる。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 機械の結果は参考で、C / NC の判断(評価の記録)は利用者が決める。結果は evaluation/auto/<id>.json の loading。
@Tags(['viewpoints'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:app_shell/app_shell.dart' show showConfirmDialog;
import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadux_lib/loadux_lib.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _only = Platform.environment['PMS_VIEWPOINTS_ONLY'] ?? '';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

/// 読み込みを、[open] するまで待たせる取得元の包み(Decorator)。
class _GatedRepository implements IQueryableEntityRepository {
  _GatedRepository(this.inner, this.gate);

  final IEntityRepository inner;
  final Completer<void> gate;

  @override
  EntityDefinition get definition => inner.definition;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async {
    await gate.future;
    return inner.find(
      take: take,
      skip: skip,
      predicate: predicate,
      orders: orders,
    );
  }

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async {
    await gate.future;
    final i = inner;
    if (i is IFilterableEntityRepository)
      return i.findFiltered(filter, take: take);
    return find(take: take);
  }

  @override
  Future<EntityPage> query(EntityQuery query) async {
    await gate.future;
    final i = inner;
    if (i is IQueryableEntityRepository) return i.query(query);
    final rows = await inner.find(take: query.take);
    return EntityPage(rows, total: rows.length);
  }

  @override
  Future<EntityRecord?> findById(String id) async {
    await gate.future;
    return inner.findById(id);
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async {
    await gate.future;
    return inner.findByParent(parentId);
  }

  @override
  Future<EntityRecord> save(EntityRecord record) => inner.save(record);

  @override
  Future<void> remove(String id) => inner.remove(id);
}

/// 読み込み中の表示の検査。問題の文を返す(無ければ空)。
List<String> _checkLoading(WidgetTester tester, Size size) {
  final out = <String>[];
  final ours =
      find.byType(LoadingIndicator).evaluate().length +
      find.byType(LoadingBar).evaluate().length;
  final raw =
      find.byType(CircularProgressIndicator).evaluate().length +
      find.byType(LinearProgressIndicator).evaluate().length;
  if (raw == 0) {
    out.add('読み込み中の表示が無い');
    return out;
  }
  // loadux_lib の部品の中の円・バーは、部品の数だけ(ほかは直接使っている)
  if (raw > ours) out.add('loadux_lib 以外の円・バーが $raw − $ours 個');
  final screen = Offset.zero & size;
  for (final f in [
    find.byType(CircularProgressIndicator),
    find.byType(LinearProgressIndicator),
  ]) {
    for (final e in f.evaluate()) {
      final r = tester.getRect(find.byWidget(e.widget));
      if (!screen.inflate(0.5).contains(r.topLeft) ||
          !screen.inflate(0.5).contains(r.bottomRight)) {
        out.add('画面からはみ出す $r');
      }
    }
  }
  if (!tester.binding.hasScheduledFrame && !tester.hasRunningAnimations) {
    out.add('アニメーションが止まっている');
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
      '読み込み中・ダイアログ(${entry.key} ${entry.value.width.toInt()}×${entry.value.height.toInt()})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 30)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: entry.value);
        await h.login('admin', 'admin-pass');
        final catalog = h.container.read(entityCatalogProvider);
        final results = <String, Map<String, Object?>>{};
        for (final s in screens) {
          final id = s['id']! as String;
          final key = s['entity']! as String;
          if (_only.isNotEmpty && !_only.split(',').contains(key)) continue;
          final original = catalog.repository(key);
          if (original == null) continue;
          final found = <String, Object?>{};
          for (final t in {
            'list': s['path']! as String,
            'new': '/e/$key/new',
          }.entries) {
            final gate = Completer<void>();
            catalog.register(_GatedRepository(original, gate));
            await h.go(t.value);
            tester.takeException();
            // 台帳の無い実体(/error へ行く)は対象外。新規の登録は、読む記録が無く、読み込み中が出なくてよい
            final isList = t.key == 'list';
            final hasPage =
                find.byType(EntityListPage).evaluate().isNotEmpty ||
                find.byType(EntityNestedPage).evaluate().isNotEmpty ||
                find.byType(EntityEditPage).evaluate().isNotEmpty;
            final problems = hasPage
                ? _checkLoading(tester, entry.value)
                : <String>[];
            if (!isList) problems.remove('読み込み中の表示が無い');
            if (_only.isNotEmpty) {
              // ignore: avoid_print
              print(
                '${t.key} ${problems} pages=${find.byType(EntityListPage).evaluate().length} edit=${find.byType(EntityEditPage).evaluate().length} loc=${h.location}',
              );
            }
            gate.complete();
            await h.settle();
            while (tester.takeException() != null) {}
            // 解放したあとも読み込み中のままなら、止まっている
            if (find.byType(CircularProgressIndicator).evaluate().isNotEmpty ||
                find.byType(LinearProgressIndicator).evaluate().isNotEmpty) {
              problems.add('解放したあとも読み込み中のまま');
            }
            found[t.key] = problems;
          }
          catalog.register(original);
          results[id] = {'path': s['path'], 'findings': found};
        }

        // 確認のダイアログ(長い文でも、ボタンが画面内に収まる)
        final dialog = <String>[];
        await h.go('/');
        final context = tester.element(find.byType(Scaffold).first);
        unawaited(
          showConfirmDialog(
            context,
            title: '削除の確認',
            message: List.filled(8, 'この操作は取り消せません。関連する記録も表示されなくなります。').join(),
            confirmLabel: '削除する',
            cancelLabel: 'キャンセル',
            destructive: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        final screen = Offset.zero & entry.value;
        for (final label in ['削除する', 'キャンセル']) {
          final f = find.text(label);
          if (f.evaluate().isEmpty) {
            dialog.add('「$label」のボタンが無い');
            continue;
          }
          final r = tester.getRect(f.first);
          if (!screen.contains(r.topLeft) || !screen.contains(r.bottomRight)) {
            dialog.add('「$label」が画面からはみ出す $r');
          }
        }
        if (tester.takeException() != null) dialog.add('ダイアログで例外');
        while (tester.takeException() != null) {}

        if (_write) {
          for (final r in results.entries) {
            final f = File('evaluation/auto/${r.key}.json');
            final data =
                jsonDecode(f.existsSync() ? f.readAsStringSync() : '{}')
                    as Map<String, Object?>;
            data['id'] = r.key;
            data['path'] = r.value['path'];
            final loading =
                (data['loading'] ??= <String, Object?>{})
                    as Map<String, Object?>;
            loading[entry.key] = r.value['findings'];
            f.writeAsStringSync(
              const JsonEncoder.withIndent('  ').convert(data),
            );
          }
          File('evaluation/auto/_dialog_${entry.key}.json').writeAsStringSync(
            const JsonEncoder.withIndent(
              '  ',
            ).convert({'size': entry.key, 'confirmDialog': dialog}),
          );
        }
        final bad = {
          for (final r in results.entries)
            if ((r.value['findings']! as Map).values.any(
              (v) => (v! as List).isNotEmpty,
            ))
              r.key: r.value['findings'],
          if (dialog.isNotEmpty) '確認のダイアログ': dialog,
        };
        // ignore: avoid_print
        print('読み込み中・ダイアログの指摘: ${bad.length} / ${results.length} 画面');
        expect(
          bad,
          isEmpty,
          reason: const JsonEncoder.withIndent('  ').convert(bad),
        );
      },
    );
  }
}
