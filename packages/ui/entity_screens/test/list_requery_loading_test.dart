import 'dart:async';

import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadux_lib/loadux_lib.dart';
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

const _def = EntityDefinition(
  key: 'hist',
  fields: [FieldDefinition(key: 'symbol'), FieldDefinition(key: 'item')],
);

/// 2 回目以降の問い合わせを、[gate] を開けるまで待たせる取得元の代役(全 5 件のうち 2 件ずつ)。
class _Gated extends InMemoryEntityRepository
    implements IQueryableEntityRepository {
  _Gated(super.definition, super.records);

  Completer<void>? gate;
  var calls = 0;

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async => (await query(EntityQuery(filter: filter, take: take))).records;

  @override
  Future<EntityPage> query(EntityQuery query) async {
    calls++;
    if (calls > 1) await gate?.future;
    final all = [
      for (final r in await super.find(take: 100000))
        if (query.keyword.isEmpty ||
            r.valueOf('symbol').contains(query.keyword))
          r,
    ];
    return EntityPage(all.skip(query.skip).take(2).toList(), total: all.length);
  }
}

Future<void> _pump(WidgetTester tester, _Gated repo) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          theme: ref.watch(lightThemeProvider),
          home: EntityListPage(
            entityKey: 'hist',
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
}

Finder get _loading => find.byWidgetPredicate(
  (w) =>
      w is LoadingIndicator ||
      w is LoadingBar ||
      w is CircularProgressIndicator ||
      w is LinearProgressIndicator,
);

List<EntityRecord> _records() => [
  for (var i = 1; i <= 5; i++)
    EntityRecord(id: '$i', values: {'symbol': 'L$i', 'item': 'a'}),
];

void main() {
  testWidgets('検索で問い合わせ直している間、読み込み中が出て、検索窓は残る', (tester) async {
    final repo = _Gated(_def, _records());
    await _pump(tester, repo);
    repo.gate = Completer<void>();
    await tester.enterText(find.byKey(const ValueKey('listSearch')), 'L5');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('listSearch')), findsOneWidget);
    expect(_loading, findsWidgets, reason: '問い合わせ中の読み込み中の表示');
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(_loading, findsNothing);
  });

  testWidgets('「さらに読み込む」の間、読み込み中が出る', (tester) async {
    final repo = _Gated(_def, _records());
    await _pump(tester, repo);
    repo.gate = Completer<void>();
    await tester.tap(find.byKey(const ValueKey('listLoadMore')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_loading, findsWidgets, reason: '続きを読む間の読み込み中の表示');
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(_loading, findsNothing);
  });
}
