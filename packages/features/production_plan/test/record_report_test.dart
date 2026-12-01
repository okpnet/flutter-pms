import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:production_plan/src/production_plan_entity_module.dart';

class _Bus implements CommandBus {
  final List<Object> executed = [];

  @override
  Future<R> execute<R>(ActionCommand<R> command) async {
    executed.add(command);
    return null as R;
  }
}

/// 生産計画(作業指示になるもの)の行の操作「レコード帳票」: 生産計画 1 件 + 子の作業指示、作業指示 1 件。
void main() {
  const module = ProductionPlanEntityModule();

  test('生産計画・作業指示の台帳に、行の操作「レコード帳票」がある(子を持たない MRP の結果などには無い)', () {
    bool has(String key) => module.definitions
        .firstWhere((d) => d.key == key)
        .rowActions
        .any((a) => a.key == recordReportActionKey);
    expect(has('opsplan'), isTrue);
    expect(has('workplan'), isTrue);
    expect(has('resplan'), isTrue); // 子(引当予約など)を持つ
    expect(has('mrppending'), isFalse);
  });

  testWidgets('生産計画の 1 件は、子の作業指示を含めた要求になり、帳票の出力の画面(kind=record)へ進む', (tester) async {
    final bus = _Bus();
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [commandBusProvider.overrideWithValue(bus)],
        child: Consumer(builder: (context, r, _) {
          ref = r;
          return const SizedBox();
        }),
      ),
    );
    final catalog = ref.read(entityCatalogProvider);
    for (final r in module.repositories()) {
      catalog.register(r);
    }
    // 子の作業指示を持つ生産計画を探す
    EntityRecord? plan;
    var children = 0;
    for (final p in await catalog.repository('opsplan')!.find(take: 100)) {
      children = (await catalog.repository('workplan')!.findByParent(p.id)).length;
      if (children > 0) {
        plan = p;
        break;
      }
    }
    expect(plan, isNotNull, reason: 'サンプルに、作業指示を持つ生産計画がある');
    await module.openRecordReport(ref, 'opsplan', plan!);
    final dest = bus.executed.single as ScreenFeatureDestination;
    expect(dest.query, {'path': '/e/opsplan', 'kind': 'record'});
    final request = ref.read(entityReportRequestsProvider)[entityReportStoreKey('/e/opsplan', record: true)]!;
    expect(request.children.map((c) => c.key), ['workplan']);
    expect(await request.loadRows(), hasLength(1));
    expect(await request.children.single.loadRows(), hasLength(children));
  });
}
