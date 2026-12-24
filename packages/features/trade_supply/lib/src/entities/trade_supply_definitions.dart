import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';

import 'supply_receive_definitions.dart';

/// 支給の「場面」。入力画面の選択肢にだけ使い、DB・ほかの機能には持ち込まない(DB へ送るのは 3 つの boolean)。
///
/// 場面を選ぶと、支給の boolean(受け取り・相手先の所有・自社の所有)と、相手(受注・発注)が決まる。
/// 「予定」の場面はロットを指定しない(在庫は動かさない)。ロットを指定する場面(顧客へ返す・返却不要・発注先から戻る・
/// 無償 → 有償の切り替え)は、同じ品目のロットを選ぶ([needsLot])。ロットを動かす・つなぐのは DB の関数 `supply_register`。
///
/// パターン: Strategy(場面ごとの boolean の組)
enum SupplyScene {
  /// 顧客から支給を受ける(予定)。受注側。
  customerSupplyPlan(
    TradeSide.order,
    '顧客から支給を受ける(予定)',
    receive: true,
    counterpartOwns: true,
    companyOwns: false,
  ),

  /// 顧客へ返す。受注側。選んだロットから払い出す(在庫が減る)。
  returnToCustomer(
    TradeSide.order,
    '顧客へ返す',
    receive: false,
    counterpartOwns: false,
    companyOwns: false,
    needsLot: true,
  ),

  /// 返却不要(譲渡)。受注側。顧客の支給材を、自社の物にする(在庫は動かさない。ロットの所有者が変わる)。
  transferToCompany(
    TradeSide.order,
    '返却不要(譲渡)',
    receive: false,
    counterpartOwns: false,
    companyOwns: true,
    needsLot: true,
  ),

  /// 発注先へ無償で渡す(予定)。発注側。自社の所有のまま。
  freeToSupplier(
    TradeSide.purchase,
    '発注先へ無償で渡す(予定)',
    receive: false,
    counterpartOwns: false,
    companyOwns: false,
  ),

  /// 発注先へ有償で渡す(予定)。発注側。販売(単価を入れる)。
  paidToSupplier(
    TradeSide.purchase,
    '発注先へ有償で渡す(予定)',
    receive: false,
    counterpartOwns: true,
    companyOwns: false,
  ),

  /// 発注先へ無償で渡す(実績)。発注側。選んだロットを、発注先へ渡すコンテナへ移す(在庫が動く。自社の所有のまま)。
  handoverFree(
    TradeSide.purchase,
    '発注先へ無償で渡す',
    receive: false,
    counterpartOwns: false,
    companyOwns: false,
    needsLot: true,
    needsContainer: true,
  ),

  /// 発注先へ有償で渡す(実績)。発注側。選んだロットを、発注先へ渡すコンテナへ移す(在庫が動く。販売。単価を入れる)。
  handoverPaid(
    TradeSide.purchase,
    '発注先へ有償で渡す',
    receive: false,
    counterpartOwns: true,
    companyOwns: false,
    needsLot: true,
    needsContainer: true,
  ),

  /// 発注先から戻る。発注側。自社の棚へ戻したロットをつなぐ。
  returnFromSupplier(
    TradeSide.purchase,
    '発注先から戻る',
    receive: true,
    counterpartOwns: false,
    companyOwns: false,
    needsLot: true,
  ),

  /// 無償 → 有償の切り替え。発注側。発注先にあるロットを、有償の支給に切り替える(起因の異常を選ぶ。単価を入れる)。
  switchToPaid(
    TradeSide.purchase,
    '無償 → 有償の切り替え',
    receive: false,
    counterpartOwns: true,
    companyOwns: false,
    needsLot: true,
    needsComplaint: true,
  );

  const SupplyScene(
    this.side,
    this.label, {
    required this.receive,
    required this.counterpartOwns,
    required this.companyOwns,
    this.needsLot = false,
    this.needsComplaint = false,
    this.needsContainer = false,
  });

  /// この場面を選べる側。
  final TradeSide side;

  /// 選択肢に出す文(値としても使う)。
  final String label;

  final bool receive;
  final bool counterpartOwns;
  final bool companyOwns;

  /// ロットの選択が要る場面(ロットを動かす・つなぐ)。
  final bool needsLot;

  /// 渡すコンテナの選択が要る場面(ロットを、このコンテナへ移す)。
  final bool needsContainer;

  /// 起因の異常の選択が要る場面(無償 → 有償の切り替え。DB は、異常を渡したときだけ切り替えと判定する)。
  final bool needsComplaint;

  /// [side] で選べる場面。
  static List<SupplyScene> of(TradeSide side) => [
    for (final s in values)
      if (s.side == side) s,
  ];

  /// 選択肢の文から場面を引く。
  static SupplyScene? byLabel(String label) =>
      values.where((s) => s.label == label).firstOrNull;

  Map<String, Object?> toJson() => {
    'scene': name,
    'side': side.name,
    'receive': receive,
    'counterpartOwns': counterpartOwns,
    'companyOwns': companyOwns,
    'needsLot': needsLot,
    'needsComplaint': needsComplaint,
    'needsContainer': needsContainer,
  };
}

/// 支給の入力画面の実体のキー(`actordersupply`・`actpursupply`)。
String supplyOperationKeyOf(TradeSide side) => side.operationKey('supply');

/// 支給の入力画面(追記のみの操作)。側(受注・発注)で同じ形。違いは、選べる場面だけ。
///
/// 手書き(`tools/entity_gen/gen.js` は触らない)。
EntityDefinition supplyOperationDefinition(TradeSide side) => EntityDefinition(
  key: supplyOperationKeyOf(side),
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
      key: 'scene',
      kind: FieldKind.choice,
      options: [for (final s in SupplyScene.of(side)) s.label],
    ),
    const FieldDefinition(key: 'quantity', kind: FieldKind.number, gt: 0),
    const FieldDefinition(
      key: 'unit_price',
      kind: FieldKind.number,
      required: false,
      ge: 0,
    ),
    // ロットの選択が要る場面で選ぶ。選べるのは、同じ品目のロット(在庫のあるもの)
    const FieldDefinition(
      key: 'lot',
      kind: FieldKind.reference,
      required: false,
      reference: supplyLotKey,
      picker: true,
      pickFilter: {'item': 'item'},
    ),
    // 充てる資材計画(任意)。指定すると、MRP が支給予定として数える(足りないぶんは支給依頼になる)。同じ品目の資材計画を選ぶ
    const FieldDefinition(
      key: 'resource_plan',
      kind: FieldKind.reference,
      required: false,
      reference: 'resplan',
      picker: true,
      pickFilter: {'item_id': 'item'},
    ),
    // 発注先へ実際に渡す場面で選ぶ、移し先のコンテナ(発注先へ渡す分を置くコンテナ)
    const FieldDefinition(
      key: 'container',
      kind: FieldKind.reference,
      required: false,
      reference: 'container',
    ),
    // 無償 → 有償の切り替えで選ぶ起因の異常(異常の機能が無いアプリでは選べない)
    const FieldDefinition(
      key: 'complaint',
      kind: FieldKind.reference,
      required: false,
      reference: 'complaint',
      picker: true,
    ),
    const FieldDefinition(
      key: 'scheduled_at',
      kind: FieldKind.date,
      required: false,
    ),
    const FieldDefinition(key: 'reason', required: false),
  ],
);

/// 支給で選ぶロットの実体のキー(選択画面だけに使う。メニューには出さない)。
const supplyLotKey = 'supplylot';

/// 支給で選ぶロット(在庫のあるロットの台帳。読み取り専用)。DB のビュー `v_visiter_valuation` の列に合わせる。
/// 品目・数量・仮止め・社外の所有・譲渡は DB の値をそのまま出す(Dart で判定しない)。
const supplyLotDefinition = EntityDefinition(
  key: supplyLotKey,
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

/// この機能の実体の定義。
final List<EntityDefinition> tradeSupplyDefinitions = [
  for (final side in TradeSide.values) supplyOperationDefinition(side),
  supplyLotDefinition,
  supplyReceiveDefinition,
  supplyReceivableDefinition,
];
