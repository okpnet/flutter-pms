import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quality/quality_api.dart' show ComplaintRegisterDestination;

import '../entities/contact_ledger_definitions.dart';
import '../i18n/strings_provider.dart';
import '../shared_master_entity_module.dart';
import 'stakeholder_destinations.dart';

/// 利害関係者(顧客・外部供給者)と担当者の画面。台帳・編集は実体の定義から作る。
///
/// 営業のメニューは顧客台帳、購買のメニューは外部供給者台帳として、同じ実体を役割で絞って開く。
/// ほかの実体が顧客(`customer`)・外部供給者(`supplier`)・運送業者(`carrier`)を参照するときの選択肢は、
/// 同じ取得元から役割で絞って登録簿に登録する。
class StakeholderModule extends SharedMasterEntityModule {
  const StakeholderModule();

  static const _complaintAction = RowAction(key: 'complaint', target: '');

  /// 利害関係者の台帳に、行の操作「苦情を登録」(品質管理の異常の登録の画面へ。利害関係者を対象にして開く)を足す。
  @override
  List<EntityDefinition> get definitions => [
    for (final d in super.definitions)
      d.key == stakeholderEntityKey ? withRowAction(d, _complaintAction) : d,
    // 顧客台帳・外部供給者台帳の「表の中の表」の担当者(読み取り専用)
    ...sharedMasterContactLedgerDefinitions,
  ];

  @override
  EntityLabels labelsOf(WidgetRef ref) {
    final t = ref.watch(sharedMasterStringsProvider);
    return ExtraFieldLabels(
      _ContactAliasLabels(super.labelsOf(ref)),
      {'$stakeholderEntityKey.complaint': t.complaintAction.stakeholder},
    );
  }

  @override
  Future<bool> handleRowAction(
    WidgetRef ref,
    RowAction action,
    EntityRecord record,
  ) async {
    if (action.key != 'complaint') return false;
    final name = record.valueOf('name');
    await ref
        .read(commandBusProvider)
        .execute(
          ComplaintRegisterDestination(
            target: 'stakeholder',
            targetId: record.id,
            targetLabel: name.isEmpty ? null : name,
          ),
        );
    return true;
  }

  static const _aliases = {
    'customer': 'is_customer',
    'supplier': 'is_supplier',
    'carrier': 'is_logistics',
  };

  /// 顧客・外部供給者の選択は、利害関係者の台帳を役割で絞って開く(台帳の画面をそのまま使う)。
  @override
  Map<String, PickAlias> get pickAliases => {
    for (final MapEntry(key: alias, value: flag) in _aliases.entries)
      alias: PickAlias(stakeholderEntityKey, filter: {flag: stakeholderRoleOn}),
  };

  @override
  String? pickTitle(WidgetRef ref, String key) {
    final t = ref.watch(sharedMasterStringsProvider).stakeholder;
    return switch (key) {
      'customer' => t.customerPick,
      'supplier' => t.supplierPick,
      'carrier' => t.carrierPick,
      _ => null,
    };
  }

  @override
  String? listTitle(
    WidgetRef ref,
    String entityKey,
    Map<String, String> filter,
  ) {
    final t = ref.watch(sharedMasterStringsProvider).stakeholder;
    if (filter.containsKey('is_customer')) return t.customerLedger;
    if (filter.containsKey('is_supplier')) return t.supplierLedger;
    return null;
  }

  /// 顧客台帳・外部供給者台帳は、役割(顧客・外部供給者・配送サービサー)の列を出さない
  /// (台帳の名前で役割が決まっていて、はい/いいえの表示に意味が無い。住所・担当者を優先する)。
  @override
  Set<String> listHiddenFields(
    WidgetRef ref,
    String entityKey,
    Map<String, String> filter,
  ) {
    if (!_aliases.values.any(filter.containsKey)) return const {};
    // 外部供給者の台帳は、運送かどうか(is_logistics)を出す。顧客・運送の台帳は役割の列を出さない。
    if (filter.containsKey('is_supplier')) {
      return {'is_customer', 'is_supplier'};
    }
    return _aliases.values.toSet();
  }

  @override
  List<MenuEntry> menuEntries(WidgetRef ref) {
    final t = ref.watch(sharedMasterStringsProvider);
    return [
      MenuEntry(
        groupId: 'sales',
        groupLabel: t.menu.sales,
        label: t.stakeholder.customerLedger,
        destination: customerLedgerDestination,
      ),
      MenuEntry(
        groupId: 'purchasing',
        groupLabel: t.menu.purchasing,
        label: t.stakeholder.supplierLedger,
        destination: supplierLedgerDestination,
      ),
      // 顧客へ何を提供するか(ISO 9001 の提供項目)。営業のメニューから開く
      MenuEntry(
        groupId: 'sales',
        groupLabel: t.menu.sales,
        label: t.stakeholder.provisionLedger,
        destination: const EntityListDestination('stakeholderprovision'),
      ),
    ];
  }

  @override
  void registerLookups(EntityCatalog catalog, Ref ref) {
    for (final MapEntry(key: alias, value: flag) in _aliases.entries) {
      catalog.registerLookup(alias, () async {
        final repository = catalog.repository(stakeholderEntityKey);
        if (repository == null) return const [];
        final records = await repository.find(take: 100000);
        return [
          for (final r in records)
            if (r.valueOf(flag) == stakeholderRoleOn)
              EntityOption(
                r.id,
                EntityCatalog.displayLabel(repository.definition, r),
              ),
        ];
      }, backing: stakeholderEntityKey);
    }
  }
}

/// 顧客台帳・外部供給者台帳の担当者(`customercontact`・`suppliercontact`)の表示名は、担当者(`contact`)と同じ。
class _ContactAliasLabels implements EntityLabels {
  const _ContactAliasLabels(this.base);

  final EntityLabels base;

  static String _key(String k) => contactLedgerEntityKeys.contains(k) ? 'contact' : k;

  @override
  String entity(String entityKey) => base.entity(_key(entityKey));

  @override
  String field(String entityKey, String fieldKey) => base.field(_key(entityKey), fieldKey);

  @override
  String reverse(String entityKey, String reverseEntityKey) =>
      base.reverse(entityKey, _key(reverseEntityKey));
}
