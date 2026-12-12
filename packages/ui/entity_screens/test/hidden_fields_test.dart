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

void main() {
  testWidgets('hiddenFields の項目は、台帳の列に出ない(ほかの列は出る)', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = EntityCatalog()
      ..register(
        InMemoryEntityRepository(
          const EntityDefinition(
            key: 'party',
            fields: [
              FieldDefinition(key: 'code'),
              FieldDefinition(
                key: 'is_customer',
                kind: FieldKind.choice,
                required: false,
                options: ['はい', 'いいえ'],
              ),
              FieldDefinition(key: 'address', required: false),
            ],
          ),
          [
            EntityRecord(
              id: 'a',
              values: {'code': 'C1', 'is_customer': 'はい', 'address': '東京'},
            ),
          ],
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: Scaffold(
              body: EntityListPage(
                entityKey: 'party',
                scope: EntityScope(
                  catalog: catalog,
                  labels: _Labels(),
                  strings: EntityScreenLocale.ja.buildSync(),
                ),
                hiddenFields: const {'is_customer'},
                onOpen: (_) async {},
                onCreate: () async {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('header.is_customer')), findsNothing);
    expect(find.byKey(const Key('header.code')), findsOneWidget);
    expect(find.byKey(const Key('header.address')), findsOneWidget);
  });
}
