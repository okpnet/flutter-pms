import 'dart:async';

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
  key: 'thing',
  inMenu: false,
  fields: [FieldDefinition(key: 'name', required: false)],
);

/// 保存が、[gate] を開けるまで終わらない取得元(保存の実行中を作る)。
class _SlowRepo extends InMemoryEntityRepository {
  _SlowRepo(super.definition);

  final gate = Completer<void>();
  int saves = 0;

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    saves++;
    await gate.future;
    return record;
  }
}

void main() {
  testWidgets('保存の実行中は、読み込み中を出し、ボタンを押せない(二重に保存しない)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _SlowRepo(_def);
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
                entityKey: 'thing',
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
    expect(find.byType(LoadingBar), findsNothing);

    await tester.tap(find.byKey(const ValueKey('actionPrimary')));
    await tester.pump();
    expect(find.byType(LoadingBar), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('actionPrimary')),
    );
    expect(button.onPressed, isNull);
    // もう一度押しても、保存は 1 回だけ
    await tester.tap(
      find.byKey(const ValueKey('actionPrimary')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(repo.saves, 1);

    repo.gate.complete();
    await tester.pumpAndSettle();
  });
}
