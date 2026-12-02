import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('照会のパスに、グループ・タブ・見出しが入り、タブの実体のキーを取り出せる', () {
    const d = InquiryDestination('cost', tabs: ['a', 'b'], tab: 'b', title: '原価の照会');
    final path = InquiryPaths.of(d);
    expect(path, startsWith('/inquiry/cost?'));
    expect(InquiryPaths.tabsOf(path), ['a', 'b']);
    expect(InquiryPaths.tabsOf('/e/a'), isNull);
    expect(const InquiryFeatureModule().locationOf(d), path);
  });

  testWidgets('タブは開いたときに作り、切り替えても状態を保つ', (tester) async {
    final built = <String>[];
    final sources = <String, InquiryTabSource>{
      for (final k in ['a', 'b'])
        k: InquiryTabSource(
          build: () {
            built.add(k);
            return Text('body-$k');
          },
          label: (_) => 'tab-$k',
        ),
    };
    await tester.pumpWidget(
      ProviderScope(
        overrides: [inquiryTabSourcesProvider.overrideWithValue(sources)],
        child: const MaterialApp(home: InquiryTabsPage(tabs: ['a', 'b'], initial: 'b')),
      ),
    );
    expect(find.text('tab-a'), findsOneWidget);
    expect(find.text('body-b'), findsOneWidget, reason: '指定したタブから開く');
    expect(built, ['b'], reason: '開いていないタブは作らない');
    await tester.tap(find.text('tab-a'));
    await tester.pumpAndSettle();
    expect(find.text('body-a'), findsOneWidget);
    await tester.tap(find.text('tab-b'));
    await tester.pumpAndSettle();
    expect(built, ['b', 'a'], reason: '戻っても作り直さない');
  });
  testWidgets('タブの数が違うグループへ移っても例外にならない(状態を使い回さない)', (tester) async {
    final sources = <String, InquiryTabSource>{
      for (final k in ['a', 'b', 'c'])
        k: InquiryTabSource(build: () => Text('body-$k'), label: (_) => 'tab-$k'),
    };
    final router = GoRouter(
      initialLocation: '/inquiry/g1?tabs=a,b',
      routes: const InquiryFeatureModule().routes,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [inquiryTabSourcesProvider.overrideWithValue(sources)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    expect(find.text('tab-b'), findsOneWidget);
    router.go('/inquiry/g2?tabs=a,b,c');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('tab-c'), findsOneWidget);
    router.go('/inquiry/g3?tabs=c');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('tab-a'), findsNothing);
  });
}
