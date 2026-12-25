import 'package:entity_screens/entity_screens.dart';

/// 返品の履歴の台帳の実体のキー。
const returnHistoryKey = 'returnhistory';

/// 返品の履歴の台帳(読み取り専用。1 行 = 返品明細 1 件。伝票の返品日・区分・相手先を明細の行に出す)。
///
/// 向き(顧客から / 仕入先・外注先へ)は返品区分の boolean(`receive`)で出す(コードで分岐しない)。
/// 追記のみの記録のため、編集・削除は出さない。
final EntityDefinition returnHistoryDefinition = EntityDefinition(
  key: returnHistoryKey,
  viewOnly: true,
  compactFlags: true,
  fields: const [
    FieldDefinition(key: 'return_at', kind: FieldKind.date, required: false, readOnly: true),
    FieldDefinition(key: 'code', required: false, readOnly: true),
    FieldDefinition(key: 'receive', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'return_kind', required: false, readOnly: true),
    FieldDefinition(key: 'stakeholder', kind: FieldKind.reference, required: false, reference: 'stakeholder', readOnly: true),
    FieldDefinition(key: 'item', kind: FieldKind.reference, required: false, reference: 'item', readOnly: true),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false, readOnly: true),
    FieldDefinition(key: 'replacement', kind: FieldKind.flag, required: false, readOnly: true),
    FieldDefinition(key: 'reason', required: false, readOnly: true),
  ],
);
