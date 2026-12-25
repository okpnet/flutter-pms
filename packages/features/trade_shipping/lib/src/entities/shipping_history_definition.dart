import 'package:entity_screens/entity_screens.dart';

/// 出荷実績の履歴の台帳の実体のキー。
const shipHistoryKey = 'shiphistory';

/// 出荷実績の履歴の台帳(読み取り専用。1 行 = 出荷実績 1 件。DB のビュー `v_shipping_record_amount`)。
///
/// 金額は顧客の通貨のまま(`amount`)と、検収日のレートで換算した基準通貨(`amount_base`。仮のレートの行は「(仮)」)。
/// 換算は DB のビューで行い、ここでは計算しない。追記のみの記録のため、編集・削除は出さない。
final EntityDefinition shipHistoryDefinition = EntityDefinition(
  key: shipHistoryKey,
  viewOnly: true,
  compactFlags: true,
  fields: const [
    FieldDefinition(key: 'shipping_date', kind: FieldKind.date, required: false, readOnly: true),
    FieldDefinition(key: 'symbol', required: false, readOnly: true),
    FieldDefinition(key: 'customer', kind: FieldKind.reference, required: false, reference: 'customer', readOnly: true),
    FieldDefinition(key: 'item', kind: FieldKind.reference, required: false, reference: 'item', readOnly: true),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(
      key: 'amount',
      kind: FieldKind.number,
      required: false,
      readOnly: true,
      money: true,
      currencyKey: 'currency_symbol',
    ),
    FieldDefinition(
      key: 'amount_base',
      kind: FieldKind.number,
      required: false,
      readOnly: true,
      money: true,
      provisionalKey: 'rate_provisional',
    ),
    FieldDefinition(key: 'currency_symbol', required: false, readOnly: true, hidden: true, inList: false),
    FieldDefinition(key: 'rate_provisional', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'order_detail', required: false, readOnly: true, hidden: true, inList: false),
  ],
);
