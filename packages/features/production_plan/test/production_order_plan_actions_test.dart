import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:production_plan/src/production_order/production_order_section.dart';
import 'package:production_plan/src/production_plan_entity_module.dart';

/// 生産指示の部品: 生産計画のカードに、行の操作(停止・再開・打ち切り)のメニューを出す。出し分けは状態の列(boolean)だけで決める。
void main() {
  const module = ProductionPlanEntityModule();

  testWidgets('生産計画のカードの「操作」に、停止と打ち切りが出る(再開は停止中の計画だけ)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1600);
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final catalog = container.read(entityCatalogProvider);
    for (final r in module.repositories()) {
      catalog.register(r);
    }
    // 停止・再開・打ち切りは、plan_change が足す操作(機能同士は依存しないため、ここでは同じ形の操作を足す)
    catalog.contributeRowActions('opsplan', const [
      RowAction(key: 'do_plan_stop', target: 'actopsstop', initialValues: {'target': RowAction.idSource}, whenNone: ['stop', 'discontinue']),
      RowAction(key: 'do_plan_resume', target: 'actopsresume', initialValues: {'target': RowAction.idSource}, whenAny: ['stop'], whenNone: ['discontinue']),
      RowAction(key: 'do_plan_discontinue', target: 'actopsdiscontinue', initialValues: {'target': RowAction.idSource}, whenNone: ['discontinue']),
    ]);
    String? resId;
    EntityRecord? plan;
    for (final p in await catalog.repository('resplan')!.find(take: 100)) {
      final ops = await catalog.repository('opsplan')!.findByParent(p.id);
      if (ops.isNotEmpty) {
        resId = p.id;
        plan = ops.first;
        break;
      }
    }
    expect(plan, isNotNull, reason: 'サンプルに生産計画がある');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ProductionOrderSection(resourcePlanId: resId!)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final id = plan!.id;
    expect(plan.valueOf('stop'), isNot(flagOn));
    await tester.tap(find.byKey(ValueKey('po-actions-$id')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('po-action-do_plan_stop-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('po-action-do_plan_discontinue-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('po-action-do_plan_resume-$id')), findsNothing);
  });
}
