import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';

/// 支給の「場面」。入力画面の選択肢にだけ使い、DB・ほかの機能には持ち込まない(DB へ送るのは 3 つの boolean)。
///
/// 場面を選ぶと、支給の boolean(受け取り・相手先の所有・自社の所有)と、相手(受注・発注)が決まる。
/// ここは、ロットを動かさない場面(支給の予定の登録)だけ。ロットを指定する場面(顧客へ返す・返却不要・発注先から戻る・
/// 無償 → 有償の切り替え)は、ロットを選べるようになってから足す(未実装)。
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
  );

  const SupplyScene(
    this.side,
    this.label, {
    required this.receive,
    required this.counterpartOwns,
    required this.companyOwns,
  });

  /// この場面を選べる側。
  final TradeSide side;

  /// 選択肢に出す文(値としても使う)。
  final String label;

  final bool receive;
  final bool counterpartOwns;
  final bool companyOwns;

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
    const FieldDefinition(
      key: 'scheduled_at',
      kind: FieldKind.date,
      required: false,
    ),
    const FieldDefinition(key: 'reason', required: false),
  ],
);

/// この機能の実体の定義。
final List<EntityDefinition> tradeSupplyDefinitions = [
  for (final side in TradeSide.values) supplyOperationDefinition(side),
];
