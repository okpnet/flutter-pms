import 'package:entity_screens/entity_screens.dart';
import 'package:entity_screens/src/pages/entity_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:theme_lib/theme_lib.dart';

class _Labels implements EntityLabels {
  @override
  String entity(String entityKey) => entityKey;
  @override
  String field(String entityKey, String fieldKey) => '$entityKey.$fieldKey';
  @override
  String reverse(String entityKey, String reverseEntityKey) => '明細';
}

const _parent = EntityDefinition(key: 'head', fields: [FieldDefinition(key: 'code')]);

const _child = EntityDefinition(
  key: 'line',
  owner: 'head',
  nest: NestedList(parent: 'head'),
  viewOnly: true,
  fields: [FieldDefinition(key: 'name', readOnly: true)],
);

/// 全 [rows] のうち、問い合わせで 1 ページずつ返す取得元(DB の代役)。問い合わせを残す。
class _Queryable extends InMemoryEntityRepository implements IQueryableEntityRepository {
  _Queryable(super.definition, super.seed, this.field);

  final String field;
  final List<EntityQuery> queries = [];

  @override
  Future<EntityPage> query(EntityQuery q) async {
    queries.add(q);
    var rows = await super.find(take: 100000);
    rows = [
      for (final r in rows)
        if ((q.keyword.isEmpty || r.valueOf(field).contains(q.keyword)) &&
            (q.ids.isEmpty || q.ids.contains(r.id)) &&
            (q.parentIds.isEmpty || q.parentIds.contains(r.parentId)))
          r,
    ];
    return EntityPage(rows.skip(q.skip).take(q.take).toList(), total: rows.length);
  }

  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async =>
      (await query(EntityQuery(filter: filter, take: take))).records;
}

void main() {
  testWidgets('親が 1 ページを超えるとき、検索は DB へ渡し、子は表示する親の分だけ読む', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final parents = _Queryable(_parent, [
      for (var i = 0; i < 250; i++) EntityRecord(id: 'h$i', values: {'code': 'H-$i'}),
    ], 'code');
    final children = _Queryable(_child, [
      for (var i = 0; i < 250; i++) EntityRecord(id: 'l$i', values: {'name': i == 240 ? '特別な酵母' : '明細$i'}, parentId: 'h$i'),
    ], 'name');
    final catalog = EntityCatalog()
      ..register(parents)
      ..register(children);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [themeLoggerProvider.overrideWithValue(const NoopLoggerProvider())],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: EntityNestedPage(
              entityKey: 'line',
              scope: EntityScope(catalog: catalog, labels: _Labels(), strings: EntityScreenLocale.ja.buildSync()),
              onAdd: (_) async {},
              onEdit: (_) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 最初: 親は先頭の 100 件だけ。子は、その 100 件の親の分を 1 回で読む(全件を読まない)
    expect(parents.queries.first.take, 100);
    expect(children.queries.single.parentIds.length, 100);
    expect(find.byKey(const ValueKey('nestedLoadMore')), findsOneWidget);

    // 検索: 親の値と子の値の両方を DB で探し、子に合った親(h240)も出る
    await tester.enterText(find.byKey(const ValueKey('nestedSearch')), '特別');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(parents.queries.any((q) => q.keyword == '特別'), isTrue);
    expect(children.queries.any((q) => q.keyword == '特別'), isTrue);
    expect(parents.queries.last.ids, {'h240'});
    expect(find.text('特別な酵母'), findsOneWidget);
    expect(find.byKey(const ValueKey('nestedLoadMore')), findsNothing);
  });
}
