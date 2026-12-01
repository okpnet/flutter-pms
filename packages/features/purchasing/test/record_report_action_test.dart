import 'package:baton_lib/baton_lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchasing/purchasing.dart';

class _Bus implements CommandBus {
  final List<Object> executed = [];

  @override
  Future<R> execute<R>(ActionCommand<R> command) async {
    executed.add(command);
    return null as R;
  }
}

/// 発注の行の操作「レコード帳票」(選んだ 1 件の発注 + 発注明細のレコードレポート)。
void main() {
  const module = PurchasingModule();

  test('発注の台帳に、行の操作「report_record」がある(明細には無い)', () {
    final d = module.definitions.firstWhere((d) => d.key == 'purchase');
    expect(d.rowActions.map((a) => a.key), contains('report_record'));
    final detail = module.definitions.firstWhere((d) => d.key == 'purdetail');
    expect(detail.rowActions.map((a) => a.key), isNot(contains('report_record')));
  });

  testWidgets('行の操作で、発注の 1 件と発注明細が要求になり、帳票の出力の画面(kind=record)へ進む', (tester) async {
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
    // 登録簿に、発注と発注明細(サンプル)を入れる
    final catalog = ref.read(entityCatalogProvider);
    for (final r in module.repositories()) {
      catalog.register(r);
    }
    final purchases = await catalog.repository('purchase')!.find(take: 10);
    expect(purchases, isNotEmpty);
    expect(
      await module.handleRowAction(ref, const RowAction(key: 'report_record', target: ''), purchases.first),
      isTrue,
    );
    final dest = bus.executed.single as ScreenFeatureDestination;
    expect(dest.featureId, 'report');
    expect(dest.query, {'path': '/e/purchase', 'kind': 'record'});
    final request = ref.read(entityReportRequestsProvider)[entityReportStoreKey('/e/purchase', record: true)]!;
    expect(request.record, isTrue);
    expect(request.children.map((c) => c.key), contains('purdetail'));
    final rows = await request.loadRows();
    expect(rows, hasLength(1));
    final detailRows = await request.children.firstWhere((c) => c.key == 'purdetail').loadRows();
    // 子は、選んだ発注の明細だけ(別の発注の明細は含まない)
    final all = await catalog.repository('purdetail')!.findByParent(purchases.first.id);
    expect(detailRows, hasLength(all.length));
  });
}
