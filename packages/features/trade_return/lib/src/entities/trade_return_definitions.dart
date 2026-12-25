import 'return_history_definition.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';

/// 返品区分の選択肢の実体のキー(顧客からの返品の区分 = `receive` が true)。
const returnKindReceiveKey = 'returnkindreceive';

/// 返品区分の選択肢の実体のキー(仕入先・外注先への返品の区分 = `receive` が false)。
const returnKindSendKey = 'returnkindsend';

/// 側ごとの返品区分の選択肢の実体のキー。
String returnKindKeyOf(TradeSide side) => switch (side) {
  TradeSide.order => returnKindReceiveKey,
  TradeSide.purchase => returnKindSendKey,
};

/// 返品の入力画面の実体のキー(`actorderreturn`・`actpurreturn`)。
String returnOperationKeyOf(TradeSide side) => side.operationKey('return');

/// ロットの選択の実体のキー(`lot_picker` が持つ。機能同士はコンパイル時に依存せず、キーだけで選択画面を開く)。
const _lotPickKey = 'lotvalpick';

/// 返品の入力画面(追記のみの操作)。側(受注・発注)で同じ形。違いは、選べる返品区分(顧客から / 仕入先へ)だけ。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。
EntityDefinition returnOperationDefinition(TradeSide side) => EntityDefinition(
  key: returnOperationKeyOf(side),
  inMenu: false,
  confirmSave: true,
  fields: [
    const FieldDefinition(
      key: 'target',
      required: false,
      readOnly: true,
      hidden: true,
    ),
    const FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    FieldDefinition(
      key: 'return_kind',
      kind: FieldKind.reference,
      reference: returnKindKeyOf(side),
    ),
    const FieldDefinition(key: 'quantity', kind: FieldKind.number, gt: 0),
    // 仕入先・外注先への返品で、払い出すロット(任意)。同じ品目のロットを、ロットの選択(`lot_picker`)で選ぶ
    if (side == TradeSide.purchase)
      const FieldDefinition(
        key: 'lot',
        kind: FieldKind.reference,
        required: false,
        reference: _lotPickKey,
        picker: true,
        pickFilter: {'item': 'item'},
      ),
    const FieldDefinition(
      key: 'replacement',
      kind: FieldKind.flag,
      required: false,
    ),
    const FieldDefinition(key: 'reason', required: false),
  ],
);

/// 返品区分の選択肢(読み取り専用。メニューには出さない)。
EntityDefinition returnKindDefinition(String key) => EntityDefinition(
  key: key,
  inMenu: false,
  viewOnly: true,
  fields: const [
    FieldDefinition(key: 'code', required: false, readOnly: true),
    FieldDefinition(key: 'name', required: false, readOnly: true),
  ],
);

/// この機能の実体の定義。
final List<EntityDefinition> tradeReturnDefinitions = [
  for (final side in TradeSide.values) returnOperationDefinition(side),
  returnKindDefinition(returnKindReceiveKey),
  returnKindDefinition(returnKindSendKey),
  returnHistoryDefinition,
];
