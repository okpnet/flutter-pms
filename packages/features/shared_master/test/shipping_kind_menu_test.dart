import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_master/src/shared_master_entity_module.dart';
import 'package:shared_master/src/shipping_kind/shipping_kind_module.dart';

void main() {
  testWidgets('配送区分は台帳(実体 shipkind)で、営業と購買の両方のメニューから同じ台帳を開く', (tester) async {
    late List<MenuEntry> entries;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            entries = const ShippingKindModule().menuEntries(ref);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(entries.map((e) => e.groupId), ['sales', 'purchasing']);
    expect(entries.map((e) => e.label).toSet(), {'配送区分台帳'});
    for (final e in entries) {
      expect(e.destination, isA<EntityListDestination>());
      expect((e.destination as EntityListDestination).entityKey, 'shipkind');
    }
    // 台帳のパス(検索・印刷・帳票は、ほかの台帳と同じ画面)
    expect(const SharedMasterEntityModule().locationOf(const EntityListDestination('shipkind')), '/e/shipkind');
  });
}
