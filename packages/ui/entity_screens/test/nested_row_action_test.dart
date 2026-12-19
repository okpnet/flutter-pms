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

/// 停止中でない明細にだけ「停止」、停止中だけ「再開」(行の値(boolean)で判定する)。
const _child = EntityDefinition(
  key: 'line',
  owner: 'head',
  nest: NestedList(parent: 'head', replacesParent: true),
  fields: [
    FieldDefinition(key: 'name', readOnly: true),
    FieldDefinition(key: 'stop', kind: FieldKind.flag, readOnly: true),
  ],
  rowActions: [
    RowAction(key: 'do_stop', target: 'x', whenAny: []),
    RowAction(key: 'do_resume', target: 'x', whenAny: ['stop']),
  ],
);

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    required bool withHandler,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final done = <String>[];
    final catalog = EntityCatalog()
      ..register(
        InMemoryEntityRepository(_parent, [
          const EntityRecord(id: 'h1', values: {'code': 'H-1'}),
        ]),
      )
      ..register(
        InMemoryEntityRepository(_child, [
          const EntityRecord(
            id: 'l1',
            values: {'name': '明細ア', 'stop': ''},
            parentId: 'h1',
          ),
          const EntityRecord(
            id: 'l2',
            values: {'name': '明細イ', 'stop': '1'},
            parentId: 'h1',
          ),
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
              onNewParent: () async {},
              onEditParent: (_) async {},
              onAction: withHandler
                  ? (a, r) async => done.add('${a.key}:${r.id}')
                  : null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nestedEdit')));
    await tester.pumpAndSettle();
    return done;
  }

  testWidgets('編集モードで子の行を選ぶと、その行の名前と、その行に使える操作だけが出る', (tester) async {
    final done = await pump(tester, withHandler: true);
    await tester.tap(find.text('明細ア'));
    await tester.pumpAndSettle();
    expect(find.text('選択中の行: 明細ア'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('actionMenu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('action:do_stop')), findsOneWidget);
    expect(find.byKey(const ValueKey('action:do_resume')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('action:do_stop')));
    await tester.pumpAndSettle();
    expect(done, ['do_stop:l1']);
  });

  testWidgets('停止中の子の行には「再開」が出る(行の boolean で判定)', (tester) async {
    await pump(tester, withHandler: true);
    await tester.tap(find.text('明細イ'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('actionMenu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('action:do_resume')), findsOneWidget);
  });

  testWidgets('親の行を選ぶと、子の選択は外れ、「追加」だけになる', (tester) async {
    await pump(tester, withHandler: true);
    await tester.tap(find.text('明細ア'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('H-1'));
    await tester.pumpAndSettle();
    expect(find.text('選択中の行: H-1'), findsOneWidget);
    expect(find.text('選択中の行: 明細ア'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('actionMenu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('action:do_stop')), findsNothing);
  });

  testWidgets('操作の処理が無いときは、子の行を選べず「操作」も出さない(従来どおり)', (tester) async {
    await pump(tester, withHandler: false);
    await tester.tap(find.text('明細ア'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('actionMenu')), findsNothing);
    expect(find.text('選択中の行: 明細ア'), findsNothing);
  });
}
