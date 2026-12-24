import 'package:entity_screens/entity_screens.dart';

/// ロットの選択の実体のキー。選択画面(`EntityPickerDestination`)・参照の項目(`FieldDefinition.reference`)が、このキーだけで使う。
const lotValPickKey = 'lotvalpick';

/// 在庫のあるロットの台帳(選択画面専用。メニューには出さない・読み取り専用)。
///
/// DB のビュー `v_visiter_valuation`(1 行 = 在庫のあるロット)の列に合わせる。
/// 品目・数量・仮止め・社外の所有・譲渡は DB の値をそのまま出す(Dart で判定しない)。
/// 品目などで絞るときは、使う側の項目の `FieldDefinition.pickFilter`(例 `{'item': 'item'}`)で行う。
const lotPickDefinition = EntityDefinition(
  key: lotValPickKey,
  inMenu: false,
  viewOnly: true,
  compactFlags: true,
  fields: [
    FieldDefinition(key: 'symbol', required: false, readOnly: true),
    FieldDefinition(
      key: 'item',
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
      key: 'held',
      kind: FieldKind.flag,
      required: false,
      readOnly: true,
    ),
    FieldDefinition(
      key: 'external_owned',
      kind: FieldKind.flag,
      required: false,
      readOnly: true,
    ),
    FieldDefinition(
      key: 'transferred',
      kind: FieldKind.flag,
      required: false,
      readOnly: true,
    ),
  ],
);
