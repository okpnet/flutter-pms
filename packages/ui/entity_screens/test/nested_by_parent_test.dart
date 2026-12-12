import 'package:data_strategist/lib.dart';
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

const _parent = EntityDefinition(
  key: 'head',
  fields: [FieldDefinition(key: 'code')],
);

const _child = EntityDefinition(
  key: 'line',
  owner: 'head',
  nest: NestedList(parent: 'head'),
  viewOnly: true,
  fields: [FieldDefinition(key: 'name', readOnly: true)],
);

/// 親を指定しない一覧を返せない取得元(GraphQL 版の明細など)。親ごとにだけ読める。
class _ByParentOnly extends InMemoryEntityRepository {
  _ByParentOnly(super.definition, super.seed);

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];
}

void main() {
  testWidgets('一覧を返せない子の取得元でも、親ごとに読んで表の中の表に出す', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final catalog = EntityCatalog()
      ..register(
        InMemoryEntityRepository(_parent, [
          const EntityRecord(id: 'h1', values: {'code': 'H-1'}),
        ]),
      )
      ..register(
        _ByParentOnly(_child, [
          const EntityRecord(id: 'l1', values: {'name': '明細ア'}, parentId: 'h1'),
        ]),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: EntityNestedPage(
              entityKey: 'line',
              scope: EntityScope(
                catalog: catalog,
                labels: _Labels(),
                strings: EntityScreenLocale.ja.buildSync(),
              ),
              onAdd: (_) async {},
              onEdit: (_) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('明細ア'), findsOneWidget);
  });
}
