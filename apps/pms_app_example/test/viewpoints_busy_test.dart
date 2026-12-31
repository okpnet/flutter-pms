// 評価の観点 ③(ローディング)の、操作の途中(保存)を検査する(段階 3 の続き)。
// 実体の新規の登録画面で「保存」を押し、取得元の保存を待たせたまま、(a) 読み込み中(loadux_lib の LoadingBar)が出る
// (b) 保存のボタンが押せない (c) もう一度押しても保存は 1 回だけ、を確かめる。入力の検査で止まって取得元の保存まで
// 届かない画面(必須の参照が空など)は、対象外(届いた画面だけ調べる)。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1(結果を書くのは PMS_VIEWPOINTS_WRITE=1)。
// 結果は evaluation/auto/<id>.json の saving。
@Tags(['viewpoints'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadux_lib/loadux_lib.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';
final _write = Platform.environment['PMS_VIEWPOINTS_WRITE'] == '1';

/// 保存を、[gate] を開けるまで待たせる取得元の包み(Decorator)。保存の呼び出しの回数を数える。
class _SlowSaveRepository implements IQueryableEntityRepository {
  _SlowSaveRepository(this.inner, this.gate);

  final IEntityRepository inner;
  final Completer<void> gate;
  int saves = 0;
  int removes = 0;

  @override
  EntityDefinition get definition => inner.definition;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) =>
      inner.find(take: take, skip: skip, predicate: predicate, orders: orders);

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async {
    final i = inner;
    if (i is IFilterableEntityRepository)
      return i.findFiltered(filter, take: take);
    return inner.find(take: take);
  }

  @override
  Future<EntityPage> query(EntityQuery query) async {
    final i = inner;
    if (i is IQueryableEntityRepository) return i.query(query);
    final rows = await inner.find(take: query.take);
    return EntityPage(rows, total: rows.length);
  }

  @override
  Future<EntityRecord?> findById(String id) => inner.findById(id);

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) =>
      inner.findByParent(parentId);

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    saves++;
    await gate.future;
    return inner.save(record);
  }

  @override
  Future<void> remove(String id) async {
    removes++;
    await gate.future;
    return inner.remove(id);
  }
}

void main() {
  final screens = [
    for (final s
        in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
                as Map<String, Object?>)['screens']!
            as List)
      if ((s as Map<String, Object?>)['entity'] != null) s,
  ];

  testWidgets(
    '保存の実行中(読み込み中・二重に押せない)',
    skip: !_enabled,
    timeout: const Timeout(Duration(minutes: 30)),
    (tester) async {
      final h = await ExampleHarness.start(tester, size: const Size(1280, 800));
      await h.login('admin', 'admin-pass');
      final catalog = h.container.read(entityCatalogProvider);
      final results = <String, Map<String, Object?>>{};
      var reached = 0;
      var deleteCount = 0;
      for (final s in screens) {
        final id = s['id']! as String;
        final key = s['entity']! as String;
        final original = catalog.repository(key);
        if (original == null) continue;
        final gate = Completer<void>();
        final slow = _SlowSaveRepository(original, gate);
        catalog.register(slow);
        await h.go('/e/$key/new');
        tester.takeException();
        final problems = <String>[];
        final primary = find.byKey(const ValueKey('actionPrimary'));
        if (primary.evaluate().isNotEmpty) {
          await tester.tap(primary.first, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 100));
          if (slow.saves > 0) {
            reached++;
            if (find.byType(LoadingBar).evaluate().isEmpty) {
              problems.add('保存の実行中に読み込み中が出ない');
            }
            final b = tester.widget<FilledButton>(primary.first);
            if (b.onPressed != null) problems.add('保存の実行中もボタンが押せる');
            await tester.tap(primary.first, warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
            if (slow.saves > 1) problems.add('保存が ${slow.saves} 回呼ばれた');
          }
        }
        gate.complete();
        await h.settle();
        while (tester.takeException() != null) {}

        // 削除の実行中(既存の行がある実体)。確認で「実行」を押したあと、削除を待たせる
        final deleteProblems = <String>[];
        var deleteReached = false;
        final gate2 = Completer<void>();
        final slow2 = _SlowSaveRepository(original, gate2);
        catalog.register(slow2);
        final rows = await tester.runAsync(() => original.find(take: 1));
        if (rows != null && rows.isNotEmpty) {
          await h.go('/e/$key/${rows.first.id}');
          tester.takeException();
          final danger = find.byKey(const ValueKey('actionDanger'));
          if (danger.evaluate().isNotEmpty) {
            await tester.ensureVisible(danger.first);
            await tester.tap(danger.first, warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 400));
            final ok = find.byKey(const ValueKey('confirmOk'));
            if (ok.evaluate().isNotEmpty) {
              await tester.tap(ok.first, warnIfMissed: false);
              await tester.pump(const Duration(milliseconds: 400));
              if (slow2.removes > 0) {
                deleteReached = true;
                if (find.byType(LoadingBar).evaluate().isEmpty) {
                  deleteProblems.add('削除の実行中に読み込み中が出ない');
                }
                final d = tester.widget<OutlinedButton>(danger.first);
                if (d.onPressed != null) deleteProblems.add('削除の実行中もボタンが押せる');
              }
            }
          }
        }
        // 削除は失敗で終わらせる(成功すると、直接開いた画面の最後のページを閉じてしまうため)
        if (deleteReached) {
          gate2.completeError(StateError('検査のための失敗'));
        } else {
          gate2.complete();
        }
        await h.settle();
        while (tester.takeException() != null) {}
        catalog.register(original);
        problems.addAll(deleteProblems);
        if (deleteReached) deleteCount++;
        results[id] = {
          'path': s['path'],
          'reached': slow.saves > 0,
          'problems': problems,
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
          data['saving'] = {
            'reached': r.value['reached'],
            'problems': r.value['problems'],
          };
          f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
        }
      }
      final bad = {
        for (final r in results.entries)
          if ((r.value['problems']! as List).isNotEmpty)
            r.key: r.value['problems'],
      };
      // ignore: avoid_print
      print(
        '保存の実行中: 指摘 ${bad.length} / ${results.length} 画面(保存まで届いた $reached 画面・削除まで届いた $deleteCount 画面)',
      );
      expect(
        bad,
        isEmpty,
        reason: const JsonEncoder.withIndent('  ').convert(bad),
      );
    },
  );
}
