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

EntityDefinition _def({required bool fixedRows}) => EntityDefinition(
  key: 'bom',
  fixedRows: fixedRows,
  fields: const [FieldDefinition(key: 'qty', kind: FieldKind.number)],
);

Future<EntityScope> _show(WidgetTester tester, EntityDefinition d) async {
  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final scope = EntityScope(
    catalog: EntityCatalog()..register(InMemoryEntityRepository(d, [EntityRecord(id: 'r1', values: {'qty': '3'})])),
    labels: _Labels(),
    strings: EntityScreenLocale.ja.buildSync(),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [themeLoggerProvider.overrideWithValue(const NoopLoggerProvider())],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          theme: ref.watch(lightThemeProvider),
          home: EntityEditPage(entityKey: 'bom', id: 'r1', scope: scope, onOpenChild: (_, _, _) async {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return scope;
}

void main() {
  testWidgets('行を固定した実体(fixedRows)の編集画面は、保存を出し、削除を出さない', (tester) async {
    final scope = await _show(tester, _def(fixedRows: true));
    expect(find.text(scope.strings.save), findsOneWidget);
    expect(find.text(scope.strings.delete), findsNothing);
  });

  testWidgets('通常の実体は、削除も出す', (tester) async {
    final scope = await _show(tester, _def(fixedRows: false));
    expect(find.text(scope.strings.delete), findsOneWidget);
  });

  test('fixedRows は行の操作を足した定義にも引き継がれる', () {
    expect(_def(fixedRows: true).withExtraRowActions(const []).fixedRows, isTrue);
  });
}
