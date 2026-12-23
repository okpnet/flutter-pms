// 生成物(tools/entity_gen/gen.js)。直接編集しない。
import 'package:entity_screens/entity_screens.dart';

/// 購買の実体の定義。キーは graphql_provider_lib のビュー(DB の列)に合わせる。
const List<EntityDefinition> purchasingDefinitions = [
  EntityDefinition(
    key: 'unrec',
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'decision_date',
        kind: FieldKind.date,
        required: false,
      ),
      FieldDefinition(key: 'deadline', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'expected_completion_date',
        kind: FieldKind.date,
        required: false,
      ),
      FieldDefinition(
        key: 'planned_shipping_date',
        kind: FieldKind.date,
        required: false,
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'unrecdetail',
    owner: 'unrec',
    nest: NestedList(
      parent: "unrec",
      where: {},
      menuGroup: "purchasing",
      replacesParent: true,
    ),
    fields: [
      FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false),
      FieldDefinition(key: 'unit_price', kind: FieldKind.number, money: true),
      FieldDefinition(
        key: 'price_adjustment',
        kind: FieldKind.number,
        required: false,
        money: true,
      ),
      FieldDefinition(
        key: 'fixed_price',
        kind: FieldKind.number,
        required: false,
        money: true,
      ),
      FieldDefinition(
        key: 'material_supply',
        kind: FieldKind.choice,
        required: false,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(
        key: 'paid_supply',
        kind: FieldKind.choice,
        required: false,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(key: 'deadline', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'item_id',
        kind: FieldKind.reference,
        reference: 'item',
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purchase',
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'stakeholder_id',
        kind: FieldKind.reference,
        reference: 'supplier',
      ),
      FieldDefinition(
        key: 'register_at',
        kind: FieldKind.date,
        required: false,
      ),
      FieldDefinition(
        key: 'purchase_order_date',
        kind: FieldKind.date,
        required: false,
      ),
      FieldDefinition(key: 'deadline', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'purchase_amount',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
        money: true,
      ),
      FieldDefinition(
        key: 'received_amount',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
        money: true,
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purdetail',
    owner: 'purchase',
    nest: NestedList(
      parent: "purchase",
      where: {},
      menuGroup: "purchasing",
      replacesParent: true,
    ),
    dimWhen: ["cancel_closed", "stop"],
    rowActions: [
      RowAction(
        key: 'reserve',
        target: 'stockrez',
        initialValues: {'purdetail': RowAction.idSource},
      ),
      RowAction(
        key: 'do_purchase_cancel',
        target: 'actpurcancel',
        initialValues: {
          'target': RowAction.idSource,
          'item': 'item_id',
          'quantity': 'quantity',
        },
        whenNone: ['cancel_closed'],
      ),
      RowAction(
        key: 'do_purchase_stop',
        target: 'actpurstop',
        initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
        whenNone: ['stop', 'cancel_closed'],
      ),
      RowAction(
        key: 'do_purchase_resume',
        target: 'actpurresume',
        initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
        whenAny: ['stop'],
      ),
      RowAction(
        key: 'do_purchase_change',
        target: 'actpurchange',
        initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
        whenNone: ['cancel_closed'],
      ),
    ],
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'trans_resource_plan_id',
        kind: FieldKind.reference,
        required: false,
        reference: 'resplan',
      ),
      FieldDefinition(
        key: 'restocking_purchase',
        kind: FieldKind.choice,
        required: false,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false),
      FieldDefinition(
        key: 'unit_price',
        kind: FieldKind.number,
        money: true,
        currencyKey: 'currency_symbol',
      ),
      FieldDefinition(
        key: 'price_adjustment',
        kind: FieldKind.number,
        required: false,
        money: true,
        currencyKey: 'currency_symbol',
      ),
      FieldDefinition(
        key: 'fixed_price',
        kind: FieldKind.number,
        required: false,
        money: true,
        currencyKey: 'currency_symbol',
      ),
      FieldDefinition(
        key: 'material_supply',
        kind: FieldKind.choice,
        required: false,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(
        key: 'paid_supply',
        kind: FieldKind.choice,
        required: false,
        options: ['はい', 'いいえ'],
      ),
      FieldDefinition(key: 'period', kind: FieldKind.date, required: false),
      FieldDefinition(
        key: 'item_id',
        kind: FieldKind.reference,
        reference: 'item',
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
      FieldDefinition(
        key: 'cancel_quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'stop',
        kind: FieldKind.flag,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'received_quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'remaining_quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'open_quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'cancel_closed',
        kind: FieldKind.flag,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'currency_symbol',
        required: false,
        readOnly: true,
        hidden: true,
        inList: false,
      ),
      FieldDefinition(
        key: 'amount_base',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
        money: true,
        provisionalKey: 'rate_provisional',
      ),
      FieldDefinition(
        key: 'rate_provisional',
        kind: FieldKind.flag,
        required: false,
        readOnly: true,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purchaserec',
    fields: [
      FieldDefinition(key: 'purchase_symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'trans_purchase_detail_id',
        kind: FieldKind.reference,
        reference: 'purdetail',
      ),
      FieldDefinition(key: 'receive_at', kind: FieldKind.date, required: false),
      FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purchaseline',
    owner: 'purchaserec',
    nest: NestedList(
      parent: 'purchaserec',
      where: {},
      menuGroup: 'purchasing',
      replacesParent: true,
    ),
    viewOnly: true,
    fields: [
      FieldDefinition(key: 'visiter_symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
        readOnly: true,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purcert',
    owner: 'purchaserec',
    fields: [
      FieldDefinition(
        key: 'trans_certificate_id',
        kind: FieldKind.reference,
        reference: 'certificate',
      ),
      FieldDefinition(
        key: 'remarks',
        kind: FieldKind.multiline,
        required: false,
      ),
    ],
  ),
  EntityDefinition(
    key: 'purchaseunreserved',
    viewOnly: true,
    fields: [
      FieldDefinition(key: 'symbol', required: false, readOnly: true),
      FieldDefinition(
        key: 'mstr_item_id',
        kind: FieldKind.reference,
        required: false,
        reference: 'item',
        readOnly: true,
      ),
      FieldDefinition(
        key: 'quantity',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'reserved',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
      FieldDefinition(
        key: 'unreserved',
        kind: FieldKind.number,
        required: false,
        readOnly: true,
      ),
    ],
  ),
];
