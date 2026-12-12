import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart' show Size, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:shared_master/shared_master.dart';
import 'package:shared_master/shared_master_api.dart';
import 'package:theme_lib/theme_lib.dart';

void main() {
  Future<void> open(WidgetTester tester, EntityListDestination start) async {
    await tester.binding.setSurfaceSize(const Size(1400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      FeatureHost(
        title: '共有マスタ',
        modules: const [SharedMasterModule()],
        entries: [FeatureHostEntry('起点', start)],
        logger: const NoopLoggerProvider(),
        overrides: [
          themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
        ],
        themeOf: (ref) => ref.watch(lightThemeProvider),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.text('起点')));
    // 起点の一覧から、台帳を開く
    container.read(commandBusProvider).execute(start);
    await tester.pumpAndSettle();
  }

  testWidgets('顧客台帳は、担当者を入れた表の中の表で開く(親は顧客だけ)', (tester) async {
    await open(tester, customerLedgerDestination);
    expect(find.byKey(const ValueKey('nestedEdit')), findsOneWidget);
    expect(find.text('北斗機械株式会社'), findsWidgets);
    expect(find.text('北斗ファスナー株式会社'), findsNothing);
  });

  testWidgets('外部供給者台帳は、外部供給者だけの表の中の表', (tester) async {
    await open(tester, supplierLedgerDestination);
    expect(find.byKey(const ValueKey('nestedEdit')), findsOneWidget);
    expect(find.text('北斗ファスナー株式会社'), findsWidgets);
    expect(find.text('北斗機械株式会社'), findsNothing);
  });
}
