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

const _def = EntityDefinition(key: 'hist', fields: [FieldDefinition(key: 'symbol'), FieldDefinition(key: 'item')]);

/// 検索・並べ替えを DB へ渡せる取得元の代役。全 [all] 件のうち、先頭から [limit] 件だけ返す。
class _Queryable extends InMemoryEntityRepository implements IQueryableEntityRepository {
  _Queryable(super.definition, super.records, {required this.limit});

  final int limit;
  final asked = <EntityQuery>[];

  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async => (await query(EntityQuery(filter: filter, take: take))).records;

  @override
  Future<EntityPage> query(EntityQuery query) async {
    asked.add(query);
    final all = [
      for (final r in await super.find(take: 100000))
        if (query.keyword.isEmpty || r.valueOf('symbol').contains(query.keyword)) r,
    ];
    return EntityPage(all.skip(query.skip).take(limit).toList(), total: all.length);
  }
}

List<EntityRecord> _records() => [
  for (var i = 1; i <= 5; i++) EntityRecord(id: '$i', values: {'symbol': 'L$i', 'item': 'a'}),
];

Future<void> _pump(WidgetTester tester, _Queryable repo) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [themeLoggerProvider.overrideWithValue(const NoopLoggerProvider())],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          theme: ref.watch(lightThemeProvider),
          home: EntityListPage(
            entityKey: 'hist',
            scope: EntityScope(catalog: EntityCatalog()..register(repo), labels: _Labels(), strings: EntityScreenLocale.ja.buildSync()),
            showCreate: false,
            onOpen: (_) async {},
            onCreate: () async {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// 表のセルの文字(検索窓の入力は除く)。
Finder _cell(String text) => find.byWidgetPredicate((w) => w is Text && w.data == text);

void main() {
  testWidgets('全件に満たない台帳は、検索の文字を、入力が止まってから取得元(DB)へ渡す', (tester) async {
    final repo = _Queryable(_def, _records(), limit: 2);
    await _pump(tester, repo);
    expect(repo.asked.length, 1);
    expect(repo.asked.first.keyword, '');
    expect(_cell('L1'), findsOneWidget);
    expect(_cell('L5'), findsNothing); // 先頭の 2 件だけ読んでいる

    await tester.enterText(find.byKey(const ValueKey('listSearch')), 'L5');
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.asked.length, 1); // まだ問い合わせない(入力が止まるのを待つ)
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repo.asked.length, 2);
    expect(repo.asked.last.keyword, 'L5');
    expect(_cell('L5'), findsOneWidget);
    expect(_cell('L1'), findsNothing);
  });

  testWidgets('全件に満たないとき「さらに読み込む」で、続きの行を足す(検索・並べ替えは保つ)', (tester) async {
    final repo = _Queryable(_def, _records(), limit: 2);
    await _pump(tester, repo);
    expect(_cell('L3'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('listLoadMore')));
    await tester.pumpAndSettle();
    expect(repo.asked.last.skip, 2);
    expect(_cell('L1'), findsOneWidget); // 先の行は残る
    expect(_cell('L3'), findsOneWidget);
    expect(_cell('L4'), findsOneWidget);
    expect(_cell('L5'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('listLoadMore')));
    await tester.pumpAndSettle();
    expect(_cell('L5'), findsOneWidget);
    expect(find.byKey(const ValueKey('listLoadMore')), findsNothing); // 全部読んだら出さない
  });

  testWidgets('全件が読めているときは、検索は画面が絞る(取得元へは問い合わせ直さない)', (tester) async {
    final repo = _Queryable(_def, _records(), limit: 100);
    await _pump(tester, repo);
    await tester.enterText(find.byKey(const ValueKey('listSearch')), 'L5');
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(repo.asked.length, 1);
    expect(_cell('L5'), findsOneWidget);
    expect(_cell('L1'), findsNothing);
    expect(find.byKey(const ValueKey('listLoadMore')), findsNothing);
  });

  test('行の操作を足した包みは、元が問い合わせを受け取れなければ、全件を読んで返す', () async {
    final catalog = EntityCatalog()
      ..contributeRowActions('hist', const [RowAction(key: 'x', target: 'other')])
      ..register(InMemoryEntityRepository(_def, _records()));
    final repo = catalog.repository('hist')! as IQueryableEntityRepository;
    final page = await repo.query(const EntityQuery(filter: {'item': 'a'}));
    expect(page.records.length, 5);
    expect(page.total, 5);
  });
}
