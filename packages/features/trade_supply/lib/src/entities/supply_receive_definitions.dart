import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';

/// 顧客支給の受入・検品の入力画面の実体のキー(`actordersupplyreceive`。受注側だけ)。
String get supplyReceiveKey => TradeSide.order.operationKey('supplyreceive');

/// 受け入れられる支給明細の実体のキー(選択画面だけに使う。メニューには出さない)。
const supplyReceivableKey = 'supplyreceivable';

/// 顧客支給の受入・検品(追記のみの操作)。受注明細の行の操作から開く。
///
/// 受け入れる支給明細(同じ受注明細の、未受入が残っているもの)を選び、合格の数量・入庫先のコンテナと、
/// 不合格の数量・仮止めで入庫するコンテナ・理由を入れる(どちらか一方だけでもよい)。
/// 保存は DB の関数 `supply_receive`(合格は入庫、不合格は支給異常を登録して仮止めで入庫。ロットは支給明細につなぐ)。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。
EntityDefinition get supplyReceiveDefinition => EntityDefinition(
  key: supplyReceiveKey,
  inMenu: false,
  confirmSave: true,
  fields: const [
    FieldDefinition(
      key: 'target',
      required: false,
      readOnly: true,
      hidden: true,
    ),
    FieldDefinition(
      key: 'item',
      kind: FieldKind.reference,
      required: false,
      reference: 'item',
      readOnly: true,
    ),
    // 受け入れる支給明細。同じ受注明細の、未受入が残っているものだけを選べる
    FieldDefinition(
      key: 'supply_detail',
      kind: FieldKind.reference,
      reference: supplyReceivableKey,
      picker: true,
      pickFilter: {'order_detail': 'target'},
    ),
    FieldDefinition(
      key: 'pass_quantity',
      kind: FieldKind.number,
      required: false,
      ge: 0,
      scale: 2,
    ),
    FieldDefinition(
      key: 'container',
      kind: FieldKind.reference,
      required: false,
      reference: 'container',
    ),
    FieldDefinition(
      key: 'fail_quantity',
      kind: FieldKind.number,
      required: false,
      ge: 0,
      scale: 2,
    ),
    FieldDefinition(
      key: 'fail_container',
      kind: FieldKind.reference,
      required: false,
      reference: 'container',
    ),
    FieldDefinition(key: 'reason', required: false),
  ],
);

/// 受け入れられる支給明細(受け取る支給で、未受入が残っているもの)。読み取り専用。
/// DB のビュー `v_supply_detail_balance` の列に合わせる。数量は DB の値をそのまま出す(Dart で計算しない)。
const supplyReceivableDefinition = EntityDefinition(
  key: supplyReceivableKey,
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
    // 絞り込み用(受注明細の id)。台帳には出さない
    FieldDefinition(
      key: 'order_detail',
      required: false,
      readOnly: true,
      hidden: true,
      inList: false,
    ),
    FieldDefinition(
      key: 'scheduled_at',
      kind: FieldKind.date,
      required: false,
      readOnly: true,
    ),
    FieldDefinition(
      key: 'quantity',
      kind: FieldKind.number,
      required: false,
      readOnly: true,
    ),
    FieldDefinition(
      key: 'linked_lot_quantity',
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
  ],
);
