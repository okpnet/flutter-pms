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

const _def = EntityDefinition(
  key: 'thing',
  fields: [
    FieldDefinition(key: 'code'),
    FieldDefinition(key: 'memo', required: false),
  ],
);

Widget _host(EntityScope scope) => ProviderScope(
  overrides: [
    themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
  ],
  child: Consumer(
    builder: (context, ref, _) => MaterialApp(
      theme: ref.watch(lightThemeProvider),
      home: Scaffold(
        body: EntityListPage(
          scope: scope,
          entityKey: 'thing',
          onOpen: (_) async {},
          onCreate: () async {},
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('台帳の列の非表示は、保存先に残り、次に開いたときも反映される', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = InMemoryColumnLayoutStore();
    EntityScope scope() => EntityScope(
      catalog: EntityCatalog()
        ..register(
          InMemoryEntityRepository(_def, [
            EntityRecord(id: 'a', values: {'code': 'C1', 'memo': 'M1'}),
          ]),
        ),
      labels: _Labels(),
      strings: EntityScreenLocale.ja.buildSync(),
      columnLayouts: store,
    );

    await tester.pumpWidget(_host(scope()));
    await tester.pumpAndSettle();
    expect(find.text('thing.memo'), findsWidgets);

    await tester.tap(find.byKey(const Key('columnChooser')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('columnToggle.memo')));
    await tester.pumpAndSettle();
    expect((await store.load('thing')).hidden, {'memo'});

    // 開き直す
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_host(scope()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('header.memo')), findsNothing);
    expect(find.byKey(const Key('header.code')), findsOneWidget);
  });
}
