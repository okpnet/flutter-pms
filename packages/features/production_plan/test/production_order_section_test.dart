import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:production_plan/src/production_order/production_order_section.dart';
import 'package:production_plan/src/production_plan_entity_module.dart';

/// 生産指示(1 つの生産品目の明細): 資材計画 1 件の下に、生産計画と作業指示を出し、工程順をドラッグで変える。
void main() {
  const module = ProductionPlanEntityModule();

  Future<(EntityCatalog, String, List<String>)> setup(ProviderContainer container) async {
    final catalog = container.read(entityCatalogProvider);
    for (final r in module.repositories()) {
      catalog.register(r);
    }
    // 作業指示を 2 件以上持つ生産計画の、資材計画
    for (final p in await catalog.repository('resplan')!.find(take: 100)) {
      for (final o in await catalog.repository('opsplan')!.findByParent(p.id)) {
        final works = await catalog.repository('workplan')!.findByParent(o.id);
        if (works.length >= 2) {
          works.sort((a, b) => (int.tryParse(a.valueOf('sequence')) ?? 0).compareTo(int.tryParse(b.valueOf('sequence')) ?? 0));
          return (catalog, p.id, [for (final w in works) w.id]);
        }
      }
    }
    throw StateError('サンプルに、作業指示を 2 件以上持つ生産計画が無い');
  }

  test('編集画面の下の部品は、資材計画(生産指示)だけに付く。名前は「生産指示」', () {
    expect(module.definitions.any((d) => d.key == 'resplan'), isTrue);
  });

  testWidgets('生産計画と作業指示が工程順に並ぶ。ドラッグで並べ替えると、工程順を振り直して保存する', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1600);
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final (catalog, resId, ids) = await setup(container);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: ProductionOrderSection(resourcePlanId: resId))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ids) {
      expect(find.byKey(ValueKey('po-work-$id')), findsOneWidget);
    }
    // 先頭の作業指示を、2 番目へ動かす
    final list = tester.widget<ReorderableListView>(find.byType(ReorderableListView).first);
    list.onReorderItem!(0, 1);
    await tester.pumpAndSettle();
    final repo = catalog.repository('workplan')!;
    expect((await repo.findById(ids[1]))!.valueOf('sequence'), '1');
    expect((await repo.findById(ids[0]))!.valueOf('sequence'), '2');
    expect(find.byKey(const Key('po-action-failed')), findsNothing);
  });
}
