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

/// 入力中の値(code)から警告の項目の値を返す取得元(警告のみ。保存は止めない)。
class _WarnRepo extends InMemoryEntityRepository implements IEntityWarningSource {
  _WarnRepo(super.definition);

  @override
  Future<Map<String, String>> warningsFor(Map<String, String> values) async =>
      {'skipwarn': values['code'] == 'X' ? 'P-1 / P-2' : ''};
}

void main() {
  testWidgets('警告の項目の値があれば編集画面に出し、空なら出さない。保存は止めない', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _WarnRepo(
      const EntityDefinition(
        key: 'rec',
        fields: [FieldDefinition(key: 'code', kind: FieldKind.choice, required: false, options: ['A', 'X'])],
      ),
    );
    final catalog = EntityCatalog()..register(repo);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [themeLoggerProvider.overrideWithValue(const NoopLoggerProvider())],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: Scaffold(
              body: EntityEditPage(
                entityKey: 'rec',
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
    expect(find.byKey(const ValueKey('entityWarning')), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('X').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('entityWarning')), findsOneWidget);
    expect(find.textContaining('P-1 / P-2'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect((await repo.find(take: 10)).length, 1);
  });
}
