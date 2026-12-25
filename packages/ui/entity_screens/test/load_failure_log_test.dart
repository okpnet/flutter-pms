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

/// 呼ばれたエラーを残すロガー。
class _RecordingLogger extends NoopLoggerProvider {
  _RecordingLogger();

  final List<({String message, Object? ex})> errors = [];

  @override
  void error(String message, {Object? ex, StackTrace? trace}) => errors.add((message: message, ex: ex));
}

class _FailingRepository extends InMemoryEntityRepository {
  _FailingRepository(super.definition, super.seed);

  @override
  Future<List<EntityRecord>> find({required int take, int skip = 0, Expression? predicate, SortExpression? orders}) async =>
      throw StateError('通信に失敗しました(代役)');
}

const _def = EntityDefinition(key: 'head', fields: [FieldDefinition(key: 'code')]);

void main() {
  testWidgets('台帳が読み込みに失敗したとき、画面は「読み込めません」と出し、原因をログに 1 度だけ残す', (tester) async {
    final logger = _RecordingLogger();
    final catalog = EntityCatalog()..register(_FailingRepository(_def, const []));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
          loggerProvider.overrideWithValue(logger),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: ref.watch(lightThemeProvider),
            home: EntityListPage(
              entityKey: 'head',
              scope: EntityScope(catalog: catalog, labels: _Labels(), strings: EntityScreenLocale.ja.buildSync()),
              onOpen: (_) async {},
              onCreate: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 再描画しても、同じエラーは 1 度だけ
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('読み込めません'), findsOneWidget);
    expect(logger.errors, hasLength(1));
    expect(logger.errors.single.message, contains('[entity_screens]'));
    expect(logger.errors.single.message, contains('head'));
    expect(logger.errors.single.ex.toString(), contains('通信に失敗しました'));
  });
}
