
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:localized_values/localized_values.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

class _VM extends ViewModel {}

class _View extends ScreenView<_VM> {
  const _View();

  @override
  Widget buildView(BuildContext context, _VM vm, ScreenDesign design) =>
      Text(context.label('demo.title'));
}

class _DemoModule extends ScreenFeatureModule {
  const _DemoModule();

  @override
  ScreenFeature get feature => ScreenFeature(
    id: 'demo',
    path: '/demo',
    titleKey: 'demo.title',
    menuGroupId: 'demo_group',
    menuGroupKey: 'demo.group',
    labels: LabelCatalog.fromJson({
      'labels': {
        'demo.title': {'ja': 'デモ', 'en': 'Demo'},
        'demo.group': {'ja': 'デモの群', 'en': 'Demo group'},
      },
    }),
    builder: (context) => ScreenBinder<_VM>(
      create: _VM.new,
      builder: (context, vm, d) => const _View(),
    ),
  );
}

void main() {
  const module = _DemoModule();

  test('遷移先をパスに変える(自分の機能だけ)。ルートは 1 つ', () {
    expect(module.locationOf(const ScreenFeatureDestination('demo')), '/demo');
    expect(module.locationOf(const ScreenFeatureDestination('other')), isNull);
    // 条件(クエリ)は、パスの後ろに付く(エンコードされる)
    expect(
      module.locationOf(const ScreenFeatureDestination('demo', query: {'path': '/e/order', 'id': 'a b'})),
      '/demo?path=%2Fe%2Forder&id=a+b',
    );
    expect(module.routes.single, isA<GoRoute>());
    expect(
      const ScreenFeatureDestination('demo').toJson()['featureId'],
      'demo',
    );
  });

  testWidgets('メニュー: グループと項目の名前を、使用言語で引く。言語を変えると変わる', (tester) async {
    late WidgetRef captured;
    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            captured = ref;
            container = ProviderScope.containerOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    var entry = module.menuEntries(captured).single;
    expect(entry.groupId, 'demo_group');
    expect(entry.groupLabel, 'デモの群');
    expect(entry.label, 'デモ');
    expect(entry.destination, isA<TopLevelDestination>());
    container.read(localeProvider.notifier).set(const Locale('en'));
    entry = module.menuEntries(captured).single;
    expect(entry.label, 'Demo');
    expect(entry.groupLabel, 'Demo group');
  });

  testWidgets('画面: 機能の固定ラベルを注入し、使用言語に従う', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: module.routes,
      initialLocation: '/demo',
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('デモ'), findsOneWidget);
    container.read(localeProvider.notifier).set(const Locale('en'));
    await tester.pumpAndSettle();
    expect(find.text('Demo'), findsOneWidget);
  });

  test('メニューに出さない機能(menuGroupId なし)は、項目を持たない', () {
    final hidden = _HiddenModule();
    expect(hidden.feature.menuGroupId, isNull);
  });
}

class _HiddenModule extends ScreenFeatureModule {
  @override
  ScreenFeature get feature => ScreenFeature(
    id: 'hidden',
    path: '/hidden',
    titleKey: 'x',
    builder: (context) => const SizedBox(),
  );
}
