import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';

import 'supply_receive_definitions.dart';

/// 顧客支給の受入(仮止め。検品の前)の入力画面の実体のキー(`actordersupplyhold`。受注側だけ)。
String get supplyHoldKey => TradeSide.order.operationKey('supplyhold');

/// 顧客支給の検品の入力画面の実体のキー(`actordersupplyinspect`。受注側だけ)。
String get supplyInspectKey => TradeSide.order.operationKey('supplyinspect');

/// 検品待ちのロットの実体のキー(選択画面だけに使う。メニューには出さない)。
const supplyInspectableKey = 'supplyinspectable';

/// 顧客支給の受入(2 段階の 1 段目。追記のみの操作)。受注明細の行の操作から開く。
///
/// 受け入れる支給明細(同じ受注明細の、未受入が残っているもの)・数量・入庫先のコンテナを入れる。
/// 保存は DB の関数 `supply_receive_hold`(仮止めで入庫し、支給明細につなぐ)。検品は [supplyInspectDefinition]。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。
EntityDefinition get supplyHoldDefinition => EntityDefinition(
  key: supplyHoldKey,
  inMenu: false,
  confirmSave: true,
  fields: const [
    FieldDefinition(key: 'target', required: false, readOnly: true, hidden: true),
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    FieldDefinition(
      key: 'supply_detail',
      kind: FieldKind.reference,
      reference: supplyReceivableKey,
      picker: true,
      pickFilter: {'order_detail': 'target'},
    ),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, gt: 0, scale: 2),
    FieldDefinition(key: 'container', kind: FieldKind.reference, reference: 'container'),
    FieldDefinition(key: 'remarks', kind: FieldKind.multiline, required: false),
  ],
);

/// 顧客支給の検品(2 段階の 2 段目。追記のみの操作)。受注明細の行の操作から開く。
///
/// 検品待ちのロット(同じ受注明細のもの)を選び、合格の数量を入れる。合格の数量だけ仮止めを外し、
/// 残りは不合格として支給異常を登録する(理由が要る。仮止めのまま)。保存は DB の関数 `supply_inspect`。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。
EntityDefinition get supplyInspectDefinition => EntityDefinition(
  key: supplyInspectKey,
  inMenu: false,
  confirmSave: true,
  fields: const [
    FieldDefinition(key: 'target', required: false, readOnly: true, hidden: true),
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    FieldDefinition(
      key: 'lot',
      kind: FieldKind.reference,
      reference: supplyInspectableKey,
      picker: true,
      pickFilter: {'order_detail': 'target'},
    ),
    FieldDefinition(key: 'pass_quantity', kind: FieldKind.number, ge: 0, scale: 2),
    FieldDefinition(key: 'reason', required: false),
  ],
);

/// 検品待ちのロット(仮止めで受け入れて、支給異常がまだ無いもの)。読み取り専用。
/// DB のビュー `v_supply_inspectable` の列に合わせる。
const supplyInspectableDefinition = EntityDefinition(
  key: supplyInspectableKey,
  inMenu: false,
  viewOnly: true,
  fields: [
    FieldDefinition(key: 'symbol', required: false, readOnly: true),
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    FieldDefinition(key: 'quantity', kind: FieldKind.number, required: false, readOnly: true),
    // 絞り込み用(受注明細の id)。台帳には出さない
    FieldDefinition(
      key: 'order_detail',
      required: false,
      readOnly: true,
      hidden: true,
      inList: false,
    ),
  ],
);
