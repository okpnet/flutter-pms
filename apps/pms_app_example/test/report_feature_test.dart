import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pms_app/contents/_shared/frames/app_main_frame.dart';
import 'package:pms_app/services/features/feature_error.dart' show featureLocationOf;
import 'package:pms_app/services/features/feature_modules.dart';

import 'support/example_harness.dart';

/// 帳票の出力(MVVM の機能 `report`)が、実物のアプリの枠(ルート・メニュー・使用言語)に載っていること。
void main() {
  _entityReportTests();
  testWidgets('メニューに「帳票」の項目があり(遷移先は /report)、画面が開く(見本の請求書がプレビューされる)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 1000);
    addTearDown(tester.view.reset);
    final h = await ExampleHarness.start(tester, size: const Size(1600, 1000));
    await h.login('admin', 'admin-pass');
    final ref = tester.element(find.byType(AppMainFrame)) as WidgetRef;
    final entries = [
      for (final m in featureModules)
        if (m is MenuContributor) ...(m as MenuContributor).menuEntries(ref),
    ].where((e) => e.groupId == 'report').toList();
    expect(entries, hasLength(1));
    expect(entries.single.groupLabel, '帳票');
    expect(entries.single.label, 'プレビューと印刷');
    final dest = entries.single.destination;
    final Object target = dest;
    final inner = target is TopLevelDestination ? target.inner : dest;
    expect(featureLocationOf(inner), '/report');

    await h.go('/report');
    expect(h.location, '/report');
    expect(find.text('請求書(見本)'), findsOneWidget);
    expect(find.text('株式会社サンプル'), findsOneWidget);
    expect(find.text('PDF を書き出す'), findsOneWidget);
  });
}

/// 台帳(実体の一覧)の見出しの「帳票」ボタン: 台帳の列・行で作る同梱の標準の帳票が、帳票の出力の画面に出る。
void _entityReportTests() {
  testWidgets('台帳の「帳票」ボタンで、その台帳の標準の帳票が開く', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 1000);
    addTearDown(tester.view.reset);
    final h = await ExampleHarness.start(tester, size: const Size(1600, 1000));
    await h.login('admin', 'admin-pass');
    await h.go('/e/unit');
    expect(find.byKey(const ValueKey('entityReport')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('entityReport')));
    await tester.pumpAndSettle();
    expect(h.location, startsWith('/report'));
    expect(h.location, contains('path=%2Fe%2Funit'));
    // 同梱の標準(台帳の列・行で作る)が、一覧に標準として出る
    expect(find.text('単位一覧'), findsWidgets);
  });
}
