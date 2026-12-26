import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:purchasing/purchasing.dart';

class _Bus implements CommandBus {
  @override
  Future<R> execute<R>(ActionCommand<R> command) async => null as R;
}

/// 取得元(GraphQL 版)の定義だけが足した読み取り専用の項目(スキップの警告)が、帳票(同梱の標準)の列・値に入る。
void main() {
  testWidgets('取得元の定義の項目 skipwarn が、レコード帳票の列と値になる', (tester) async {
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [commandBusProvider.overrideWithValue(_Bus())],
        child: Consumer(builder: (context, r, _) {
          ref = r;
          return const SizedBox();
        }),
      ),
    );
    const module = PurchasingModule();
    final base = module.definitions.firstWhere((d) => d.key == 'purchaserec');
    final withWarn = EntityDefinition(
      key: base.key,
      fields: [
        ...base.fields,
        const FieldDefinition(key: 'skipwarn', kind: FieldKind.text, required: false, readOnly: true),
      ],
    );
    final catalog = ref.read(entityCatalogProvider);
    catalog.register(
      InMemoryEntityRepository(withWarn, [
        EntityRecord(id: 'r1', values: {'skipwarn': 'P-1 / P-2'}),
      ]),
    );
    final record = (await catalog.repository('purchaserec')!.find(take: 10)).single;
    await module.openRecordReport(ref, 'purchaserec', record);
    final request = ref.read(entityReportRequestsProvider)[entityReportStoreKey('/e/purchaserec', record: true)]!;
    expect(request.columns.map((c) => c.key), contains('skipwarn'));
    final rows = await request.loadRows();
    expect(rows.single['skipwarn'], 'P-1 / P-2');
  });
}
