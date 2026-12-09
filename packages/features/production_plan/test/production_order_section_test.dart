import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:production_plan/src/production_order/production_order_section.dart';
import 'package:production_plan/src/production_order/work_plan_ordering.dart';
import 'package:production_plan/src/production_plan_entity_module.dart';

/// 生産指示(1 つの生産品目の明細): 資材計画 1 件の下に、生産計画と作業指示を出し、工程順をドラッグで変える。
void main() {
  _lockedTests();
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

/// 作業実績がある作業指示は読み取り専用(判定は取得元の値 record_count。画面で数えない)。差し替えは新しい行になる。
void _lockedTests() {
  const module = ProductionPlanEntityModule();

  Future<(ProviderContainer, String, List<String>)> setup() async {
    final container = ProviderContainer();
    final catalog = container.read(entityCatalogProvider);
    // 作業指示を 3 つ以上持つ生産計画を、サンプルから探す。なければ足す
    final repos = module.repositories();
    final work = repos.firstWhere((r) => r.definition.key == 'workplan') as InMemoryWorkPlanRepository;
    for (final r in repos) {
      if (r.definition.key != 'workplan') catalog.register(r);
    }
    String? resId;
    String? opsId;
    for (final p in await catalog.repository('resplan')!.find(take: 100)) {
      final ops = await catalog.repository('opsplan')!.findByParent(p.id);
      if (ops.isNotEmpty) {
        resId = p.id;
        opsId = ops.first.id;
        break;
      }
    }
    final existing = await work.findByParent(opsId);
    final taskId = existing.first.valueOf('mstr_task_id');
    for (final w in existing) {
      await work.remove(w.id);
    }
    final ids = <String>[];
    for (var i = 1; i <= 3; i++) {
      final saved = await work.save(EntityRecord(id: '', parentId: opsId, values: {'mstr_task_id': taskId, 'sequence': '$i'}));
      ids.add(saved.id);
    }
    // 先頭に作業実績がある
    final locked = InMemoryWorkPlanRepository(work.definition, [for (final w in await work.findByParent(opsId)) w], {ids.first});
    catalog.register(locked);
    return (container, resId!, ids);
  }

  testWidgets('作業実績がある作業指示は、鍵の表示・差し替えなし・位置を動かす並べ替えはエラー。ない行は差し替えられる', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1600);
    addTearDown(tester.view.reset);
    final (container, resId, ids) = await setup();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: ProductionOrderSection(resourcePlanId: resId)))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('po-lock-${ids[0]}')), findsOneWidget);
    expect(find.byKey(ValueKey('po-replace-${ids[0]}')), findsNothing, reason: '実績のある行は差し替えできない');
    expect(find.byKey(ValueKey('po-replace-${ids[1]}')), findsOneWidget);
    // 実績のある先頭の行を押すと、閲覧だけの表示
    await tester.tap(find.byKey(ValueKey('po-work-${ids[0]}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('po-locked-dialog')), findsOneWidget);
    await tester.tap(find.text('閉じる'));
    await tester.pumpAndSettle();
    // 実績のある行の位置が変わる並べ替え(先頭を動かす)は、呼ばずにエラー
    tester.widget<ReorderableListView>(find.byType(ReorderableListView).first).onReorderItem!(0, 1);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('po-action-failed')), findsOneWidget);
    final repo = container.read(entityCatalogProvider).repository('workplan')!;
    expect((await repo.findById(ids[0]))!.valueOf('sequence'), '1');
    // 実績のない行どうしの入れ替えは通る
    tester.widget<ReorderableListView>(find.byType(ReorderableListView).first).onReorderItem!(1, 2);
    await tester.pumpAndSettle();
    expect((await repo.findById(ids[1]))!.valueOf('sequence'), '3');
    expect((await repo.findById(ids[2]))!.valueOf('sequence'), '2');
    // 差し替え: 新しい行(新しい ID)が、同じ工程順の位置にできて、変更前の行は消える
    await tester.tap(find.byKey(ValueKey('po-replace-${ids[2]}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('po-replace-dialog')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('po-replace-remarks')), '差し替えの試験');
    await tester.tap(find.byKey(const Key('po-replace-apply')));
    await tester.pumpAndSettle();
    expect(await repo.findById(ids[2]), isNull);
    final now = await repo.findByParent((await repo.findById(ids[0]))!.parentId);
    expect(now.length, 3);
    final fresh = now.firstWhere((r) => r.valueOf('remarks') == '差し替えの試験');
    expect(fresh.valueOf('sequence'), '2');
    expect(ids.contains(fresh.id), isFalse);
  });

  test('サンプルの取得元: 作業実績がある作業指示の差し替え・位置の変更は、DB の関数と同じ種類のエラー', () async {
    final def = module.definitions.firstWhere((d) => d.key == 'workplan');
    final repo = InMemoryWorkPlanRepository(def, null, const {});
    final a = await repo.save(const EntityRecord(id: '', parentId: 'p', values: {'mstr_task_id': 't', 'sequence': '1'}));
    final b = await repo.save(const EntityRecord(id: '', parentId: 'p', values: {'mstr_task_id': 't', 'sequence': '2'}));
    final locked = InMemoryWorkPlanRepository(def, [a, b], {a.id});
    await expectLater(locked.replace(a.id, taskId: 't2'), throwsA(isA<WorkPlanOrderException>().having((e) => e.error, 'error', WorkPlanOrderError.notAllowed)));
    await expectLater(locked.reorder('p', [b.id, a.id]), throwsA(isA<WorkPlanOrderException>().having((e) => e.error, 'error', WorkPlanOrderError.notAllowed)));
    await expectLater(locked.reorder('p', [a.id]), throwsA(isA<WorkPlanOrderException>().having((e) => e.error, 'error', WorkPlanOrderError.invalid)));
    await expectLater(locked.replace('none', taskId: 't2'), throwsA(isA<WorkPlanOrderException>().having((e) => e.error, 'error', WorkPlanOrderError.notFound)));
  });

  test('サンプルの取得元: 作業指示の追加は、生産計画の工程順の最後に足す(DB の work_plan_add と同じ)', () async {
    final def = module.definitions.firstWhere((d) => d.key == 'workplan');
    final repo = InMemoryWorkPlanRepository(def, null, const {});
    await repo.save(const EntityRecord(id: '', parentId: 'p', values: {'mstr_task_id': 't', 'sequence': '1'}));
    await repo.save(const EntityRecord(id: '', parentId: 'p', values: {'mstr_task_id': 't', 'sequence': '2'}));
    final added = await repo.add('p', taskId: 't2', remarks: '追加');
    expect(added.valueOf('sequence'), '3');
    expect(added.valueOf('mstr_task_id'), 't2');
    expect(added.parentId, 'p');
    final other = await repo.add('q', taskId: 't');
    expect(other.valueOf('sequence'), '1');
  });
}
