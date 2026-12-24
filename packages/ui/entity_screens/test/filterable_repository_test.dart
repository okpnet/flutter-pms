import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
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
  String reverse(String entityKey, String reverseEntityKey) => reverseEntityKey;
}

const _def = EntityDefinition(key: 'lot', fields: [FieldDefinition(key: 'symbol'), FieldDefinition(key: 'item')]);

/// 絞り込みを受け取る取得元(DB 側で絞る代役)。全件の読み込み(find)が呼ばれたかを残す。
class _Filterable extends InMemoryEntityRepository implements IFilterableEntityRepository {
  _Filterable(super.definition, super.records);

  final asked = <Map<String, String>>[];
  int findCalls = 0;

  @override
  Future<List<EntityRecord>> find({required int take, int skip = 0, Expression? predicate, SortExpression? orders}) {
    findCalls++;
    return super.find(take: take, skip: skip, predicate: predicate, orders: orders);
  }

  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async {
    asked.add(filter);
    return [
      for (final r in await super.find(take: take))
        if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ];
  }
}

List<EntityRecord> _records() => [
  EntityRecord(id: '1', values: {'symbol': 'L1', 'item': 'a'}),
  EntityRecord(id: '2', values: {'symbol': 'L2', 'item': 'b'}),
];

void main() {
  testWidgets('一覧は、取得元が絞り込みを受け取れるなら、全件を読まずに絞り込みを渡す', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Filterable(_def, _records());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [themeLoggerProvider.overrideWithValue(const NoopLoggerProvider())],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: EntityListPage(
              entityKey: 'lot',
              filter: const {'item': 'a'},
              scope: EntityScope(
                catalog: EntityCatalog()..register(repo),
                labels: _Labels(),
                strings: EntityScreenLocale.ja.buildSync(),
              ),
              showCreate: false,
              onOpen: (_) async {},
              onCreate: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.asked, [
      {'item': 'a'},
    ]);
    expect(repo.findCalls, 0);
    expect(find.text('L1'), findsOneWidget);
    expect(find.text('L2'), findsNothing);
  });

  test('行の操作を足した包みは、元が絞り込みを受け取れなければ、全件を読んで絞る', () async {
    final catalog = EntityCatalog()
      ..contributeRowActions('lot', const [RowAction(key: 'x', target: 'other')])
      ..register(InMemoryEntityRepository(_def, _records()));
    final repo = catalog.repository('lot')! as IFilterableEntityRepository;
    expect((await repo.findFiltered({'item': 'b'}, take: 10)).map((r) => r.id), ['2']);
  });
}

