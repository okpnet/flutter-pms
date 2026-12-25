import 'package:entity_screens/entity_screens.dart';

/// 支給の履歴の台帳の実体のキー。
const supplyHistoryKey = 'supplyhistory';

/// 支給の履歴の台帳(読み取り専用。1 行 = 支給明細 1 件。予定を含む。DB のビュー `v_supply_detail_balance`)。
///
/// 受け取り・所有・有償は DB の boolean の列をそのまま出す(「場面」の文字は組み立てない)。
/// 未受入・今の数量(発注先にある量)・有償の請求額は、ビューの列を出す(Dart で計算しない)。
/// 追記のみの記録のため、編集・削除は出さない。
final EntityDefinition supplyHistoryDefinition = EntityDefinition(
  key: supplyHistoryKey,
  viewOnly: true,
  compactFlags: true,
  fields: const [
    FieldDefinition(key: 'scheduled_at', kind: FieldKind.date, required: false, readOnly: true),
    FieldDefinition(key: 'symbol', required: false, readOnly: true),
    FieldDefinition(key: 'stakeholder', kind: FieldKind.reference, required: false, reference: 'stakeholder', readOnly: true),
    FieldDefinition(key: 'item', kind: FieldKind.reference, required: false, reference: 'item', readOnly: true),
    FieldDefinition(key: 'receive', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'counterpart_owns', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'company_owns', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(key: 'linked_lot_quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(key: 'remaining_quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(key: 'current_quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(key: 'paid_supply', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'paid_by_switch', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'unit_price', kind: FieldKind.number, required: false, readOnly: true, money: true),
    FieldDefinition(key: 'paid_amount', kind: FieldKind.number, required: false, readOnly: true, money: true),
    FieldDefinition(key: 'order_detail', required: false, readOnly: true, hidden: true, inList: false),
    FieldDefinition(key: 'purchase_detail', required: false, readOnly: true, hidden: true, inList: false),
  ],
);
