import 'package:entity_screens/entity_screens.dart';

import 'shipping_history_definition.dart';

/// 出荷実績の入力画面の実体のキー。
const shipRecordKey = 'actshiprecord';

/// 行の操作を足す先(出荷オーダー明細の台帳。出荷予定の子)の実体のキー。
const shipLineKey = 'shipline';

/// 出荷実績の入力画面(追記のみの操作。受注側だけ)。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。数量は受注明細の残以下(DB が `OPR02` で止める)。
final EntityDefinition shipRecordDefinition = EntityDefinition(
  key: shipRecordKey,
  inMenu: false,
  confirmSave: true,
  fields: const [
    FieldDefinition(
      key: 'target',
      required: false,
      readOnly: true,
      hidden: true,
    ),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, gt: 0),
    FieldDefinition(key: 'date', kind: FieldKind.date, required: false),
    FieldDefinition(key: 'remarks', kind: FieldKind.multiline, required: false),
  ],
);

/// この機能の実体の定義。
final List<EntityDefinition> tradeShippingDefinitions = [shipRecordDefinition, shipHistoryDefinition];
