import 'package:entity_screens/entity_screens.dart';

/// 部品表の実体のキー。
const bomKey = 'bom';

/// 部品表の編集(`mstr_item_tree`。1 行 = 親の品目の下の部品 1 つ)。
///
/// 親 1 つあたりの所要量(`quantity`。DB は小数 6 桁)と備考だけを直す。行の追加・削除と親子の付け替えは
/// 品目体系の画面の仕事のため、ここでは出さない([EntityDefinition.fixedRows])。
/// 手書き(`tools/entity_gen/gen.js` の対象外)。
final EntityDefinition bomDefinition = EntityDefinition(
  key: bomKey,
  fixedRows: true,
  fields: const [
    FieldDefinition(key: 'parent', kind: FieldKind.reference, required: false, reference: 'item', readOnly: true),
    FieldDefinition(key: 'item', kind: FieldKind.reference, required: false, reference: 'item', readOnly: true),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, gt: 0, scale: 6),
    FieldDefinition(key: 'remarks', kind: FieldKind.multiline, required: false),
  ],
);
