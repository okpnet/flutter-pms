// 評価の観点 ①②(見切れ・不要)の、残りの 2 つを検査にする。
//  (1) 長い値: 実体の取得元を、文字の項目を長い値(空白の無い日本語 120 文字)・数値を大きな値にした行を返す包みに替えて、
//      台帳と編集(既存の行)を 3 つの大きさで開き、描画の溢れ・例外が出ないかを確かめる。
//  (2) チェックボックス・スイッチのラベル: 新規の編集に出る真偽の入力が、実体の定義の真偽の項目(隠していない)の名称で、
//      定義に無い(不要)入力が無く、定義の真偽の項目がすべて出ている(モレ)ことを確かめる。
//
// 通常の `flutter test` では実行しない。実行: PMS_VIEWPOINTS=1。
@Tags(['viewpoints'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart' show entityCatalogProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/example_harness.dart';

final _enabled = Platform.environment['PMS_VIEWPOINTS'] == '1';

const _sizes = {
  'mobile': Size(390, 800),
  'tablet': Size(820, 1180),
  'pc': Size(1280, 800),
};

final _longText = '非常に長い値の見本となる文字列' * 9; // 空白なし・約 126 文字

/// 文字・数値の項目を長い値にした行を返す取得元の包み(Decorator)。
class _LongValueRepository implements IQueryableEntityRepository {
  _LongValueRepository(this.inner);

  final IEntityRepository inner;

  @override
  EntityDefinition get definition => inner.definition;

  EntityRecord _long(EntityRecord r) {
    final v = {...r.values};
    for (final f in definition.fields) {
      switch (f.kind) {
        case FieldKind.text:
        case FieldKind.multiline:
          v[f.key] = _longText;
        case FieldKind.number:
          v[f.key] = '12345678901234567.123456';
        default:
          break;
      }
    }
    return r.copyWith(values: v);
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => [
    for (final r in await inner.find(
      take: take,
      skip: skip,
      predicate: predicate,
      orders: orders,
    ))
      _long(r),
  ];

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async {
    final i = inner;
    final rows = i is IFilterableEntityRepository
        ? await i.findFiltered(filter, take: take)
        : await inner.find(take: take);
    return [for (final r in rows) _long(r)];
  }

  @override
  Future<EntityPage> query(EntityQuery query) async {
    final i = inner;
    if (i is IQueryableEntityRepository) {
      final p = await i.query(query);
      return EntityPage([for (final r in p.records) _long(r)], total: p.total);
    }
    final rows = await inner.find(take: query.take);
    return EntityPage([for (final r in rows) _long(r)], total: rows.length);
  }

  @override
  Future<EntityRecord?> findById(String id) async {
    final r = await inner.findById(id);
    return r == null ? null : _long(r);
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => [
    for (final r in await inner.findByParent(parentId)) _long(r),
  ];

  @override
  Future<EntityRecord> save(EntityRecord record) => inner.save(record);

  @override
  Future<void> remove(String id) => inner.remove(id);
}

List<Map<String, Object?>> _screens() => [
  for (final s
      in (jsonDecode(File('evaluation/manifest.json').readAsStringSync())
              as Map<String, Object?>)['screens']!
          as List)
    if ((s as Map<String, Object?>)['entity'] != null)
      s.cast<String, Object?>(),
];

void main() {
  for (final e in _sizes.entries) {
    testWidgets(
      '長い値(${e.key})',
      skip: !_enabled,
      timeout: const Timeout(Duration(minutes: 40)),
      (tester) async {
        final h = await ExampleHarness.start(tester, size: e.value);
        await h.login('admin', 'admin-pass');
        final catalog = h.container.read(entityCatalogProvider);
        final problems = <String>[];
        var pages = 0;
        var withLong = 0;
        for (final s in _screens()) {
          final key = s['entity']! as String;
          final original = catalog.repository(key);
          if (original == null) continue;
          catalog.register(_LongValueRepository(original));
          final rows = await tester.runAsync(() => original.find(take: 1));
          final targets = [
            '台帳: /e/$key',
            if (rows != null && rows.isNotEmpty)
              '編集: /e/$key/${rows.first.id}',
          ];
          for (final t in targets) {
            await h.go(t.split(': ').last);
            pages++;
            if (find.textContaining('非常に長い値').evaluate().isNotEmpty) withLong++;
            var n = 0;
            Object? ex;
            while ((ex = tester.takeException()) != null && n < 3) {
              n++;
              final first = ex.toString().split('\n').first;
              problems.add('$key ${t.split(': ').first}: $first');
            }
          }
          catalog.register(original);
        }
        // ignore: avoid_print
        print('長い値(${e.key}): $pages 画面(長い値が描かれた $withLong)/ 指摘 ${problems.length}');
        for (final p in problems) {
          // ignore: avoid_print
          print('  $p');
        }
        expect(withLong, greaterThan(20));
        expect(problems, isEmpty);
      },
    );
  }

  testWidgets(
    'チェックボックス・スイッチのラベル(不要・モレ)',
    skip: !_enabled,
    timeout: const Timeout(Duration(minutes: 30)),
    (tester) async {
      final h = await ExampleHarness.start(tester, size: _sizes['pc']!);
      await h.login('admin', 'admin-pass');
      final catalog = h.container.read(entityCatalogProvider);
      final problems = <String>[];
      var checked = 0;
      for (final s in _screens()) {
        final key = s['entity']! as String;
        final def = catalog.repository(key)?.definition;
        if (def == null) continue;
        await h.go('/e/$key/new');
        tester.takeException();
        if (find.byType(EntityEditPage).evaluate().isEmpty) continue;
        final scope = tester.widget<EntityEditPage>(find.byType(EntityEditPage).first).scope;
        final flags = {
          for (final f in def.fields)
            if (f.inEdit &&
                !f.hidden &&
                !f.readOnly &&
                !def.viewOnly &&
                (f.kind == FieldKind.flag || f.isYesNoChoice))
              f.key: scope.labels.field(key, f.key),
        };
        final tiles = <String, String>{};
        for (final w in tester.widgetList<Widget>(
          find.byWidgetPredicate(
            (w) => w is CheckboxListTile || w is SwitchListTile,
          ),
        )) {
          final k = (w.key as ValueKey?)?.value as String?;
          final title = w is CheckboxListTile
              ? w.title
              : (w as SwitchListTile).title;
          final text = title is Text ? (title.data ?? '') : '';
          tiles[k ?? '(キー無し:$text)'] = text;
        }
        for (final t in tiles.entries) {
          checked++;
          final fk = t.key.startsWith('flag:') ? t.key.substring(5) : null;
          if (fk == null || !flags.containsKey(fk)) {
            problems.add('$key: 定義に無い真偽の入力(不要) "${t.value}" (${t.key})');
          } else if (!t.value.contains(flags[fk]!)) {
            problems.add('$key: ラベルが名称と違う "${t.value}" ≠ "${flags[fk]}"');
          } else if (t.value.trim().isEmpty) {
            problems.add('$key: ラベルが空 (${t.key})');
          }
        }
        for (final f in flags.keys) {
          if (!tiles.containsKey('flag:$f')) problems.add('$key: 真偽の項目 $f が出ていない(モレ)');
        }
        while (tester.takeException() != null) {}
      }
      // ignore: avoid_print
      print('真偽のラベル: $checked 件 / 指摘 ${problems.length}');
      for (final p in problems) {
        // ignore: avoid_print
        print('  $p');
      }
      expect(checked, greaterThan(0));
      expect(problems, isEmpty);
    },
  );
}
