import 'package:entity_screens/entity_screens.dart';
import 'package:entity_screens/src/pages/entity_scope.dart' show columnsOf;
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
  const yesNo = FieldDefinition(
    key: 'is_customer',
    kind: FieldKind.choice,
    required: false,
    options: ['はい', 'いいえ'],
  );
  const plain = FieldDefinition(
    key: 'rank',
    kind: FieldKind.choice,
    required: false,
    options: ['A', 'B'],
  );

  test('選択肢が はい・いいえ だけの選択は、真偽として扱う', () {
    expect(yesNo.isYesNoChoice, isTrue);
    expect(plain.isYesNoChoice, isFalse);
  });

  test('台帳: はい は中央の ✓、いいえ・空は空', () {
    final cols = columnsOf(
      const EntityDefinition(key: 'x', fields: [yesNo, plain]),
      _Labels(),
      const {},
    );
    final c = cols.firstWhere((c) => c.key == 'is_customer');
    expect(c.textAlign, TextAlign.center);
    EntityRecord r(String v) =>
        EntityRecord(id: 'a', values: {'is_customer': v});
    expect(c.getter(r('はい')), '✓');
    expect(c.getter(r('いいえ')), '');
    expect(c.getter(r('')), '');
    final p = cols.firstWhere((c) => c.key == 'rank');
    expect(p.textAlign, isNot(TextAlign.center));
  });

  testWidgets('編集: チェックボックスで入力し、保存すると はい・いいえ で残る', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = InMemoryEntityRepository(
      const EntityDefinition(
        key: 'role',
        fields: [
          FieldDefinition(key: 'code'),
          yesNo,
        ],
      ),
      [
        EntityRecord(id: 'r1', values: {'code': 'C', 'is_customer': 'いいえ'}),
      ],
    );
    final catalog = EntityCatalog()..register(repo);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: Scaffold(
              body: EntityEditPage(
                entityKey: 'role',
                id: 'r1',
                scope: EntityScope(
                  catalog: catalog,
                  labels: _Labels(),
                  strings: EntityScreenLocale.ja.buildSync(),
                ),
                onOpenChild: (_, _, _) async {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await tester.tap(find.byKey(const ValueKey('flag:is_customer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect((await repo.findById('r1'))!.valueOf('is_customer'), 'はい');
  });
}
