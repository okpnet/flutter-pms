import 'package:entity_screens/entity_screens.dart';

/// 担当者を、顧客台帳・外部供給者台帳の「表の中の表」で出す実体のキー(読み取り専用。親は利害関係者)。
const List<String> contactLedgerEntityKeys = [
  'customercontact',
  'suppliercontact',
];

/// 担当者の表の中の表の定義(顧客台帳・外部供給者台帳。役割の絞り込みで、どちらの台帳が開くかが決まる)。
/// 項目は担当者(`contact`)と同じで、すべて読み取り専用。
final List<EntityDefinition> sharedMasterContactLedgerDefinitions = [
  for (final (key, role) in [
    ('customercontact', 'is_customer'),
    ('suppliercontact', 'is_supplier'),
  ])
    EntityDefinition(
      key: key,
      owner: 'stakeholder',
      viewOnly: true,
      nest: NestedList(
        parent: 'stakeholder',
        where: {role: 'はい'},
        replacesParent: true,
      ),
      fields: const [
        FieldDefinition(key: 'name', readOnly: true, required: false),
        FieldDefinition(key: 'dept', readOnly: true, required: false),
        FieldDefinition(key: 'tel', readOnly: true, required: false),
        FieldDefinition(key: 'mail', readOnly: true, required: false),
      ],
    ),
];
