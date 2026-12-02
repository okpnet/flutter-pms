import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../entities/shared_master_labels.dart';
import '../i18n/strings_provider.dart';

/// 配送区分のメニュー。配送区分は台帳(実体 `shipkind`。[SharedMasterEntityModule])で、画面・ルートはそちらが持つ。
/// ここは、トップメニューの「営業」「購買」の両方から同じ台帳を開く項目だけを出す。
class ShippingKindModule implements FeatureModule, MenuContributor {
  const ShippingKindModule();

  @override
  List<RouteBase> get routes => const [];

  @override
  String? locationOf(PageDestination<Object?> destination) => null;

  @override
  List<MenuEntry> menuEntries(WidgetRef ref) {
    final t = ref.watch(sharedMasterStringsProvider);
    final label = SharedMasterLabels(t).entity('shipkind');
    return [
      for (final (id, group) in [
        ('sales', t.menu.sales),
        ('purchasing', t.menu.purchasing),
      ])
        MenuEntry(
          groupId: id,
          groupLabel: group,
          label: label,
          destination: const EntityListDestination('shipkind'),
        ),
    ];
  }

  @override
  void registerHandlers(CommandHandlerRegistry registry, Ref ref) {}
}
