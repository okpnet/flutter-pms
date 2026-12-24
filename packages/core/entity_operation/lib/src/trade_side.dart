import 'package:entity_screens/entity_screens.dart';

/// 取引の側(受注側・発注側)。返品・支給など、受注と発注の両方に同じ形で現れる操作の違いを、1 か所に持つ。
///
/// 操作の機能は、側ごとに画面・関数の呼び出しを書き分けず、この値で実体のキー・行の操作を決める。
///
/// パターン: Strategy(側ごとの違いを値に閉じ込める)
enum TradeSide {
  /// 受注側(顧客との取引。受注明細)。
  order('orderdetail', 'order'),

  /// 発注側(仕入先・外注先との取引。発注明細)。
  purchase('purdetail', 'pur');

  const TradeSide(this.detailEntityKey, this.keyInfix);

  /// 操作の行を持つ明細の実体のキー(受注明細・発注明細)。
  final String detailEntityKey;

  /// 操作の実体のキーに入れる側の印(例: `act` + `order` + `return` → `actorderreturn`)。
  final String keyInfix;

  /// 操作の実体のキー(`act` + 側 + 操作名)。
  String operationKey(String operation) => 'act$keyInfix$operation';

  /// 明細の行の操作(別の実体の新規登録を開く)。対象(`target`)に明細の id、品目(`item`)に行の品目を渡す。
  ///
  /// [extraInitialValues] は、操作の実体の項目のキー → この行の項目のキー(例: 数量の初期値)。
  /// [labels] は、操作の名称(言語コード → 名称)。
  /// [whenNone] は、この行がオンのときは出さない状態の列(例: 全部キャンセル済み `cancel_closed`)。
  RowAction rowAction({
    required String operation,
    required String actionKey,
    Map<String, String> extraInitialValues = const {},
    List<String> whenNone = const [],
    Map<String, String> labels = const {},
  }) => RowAction(
    key: actionKey,
    target: operationKey(operation),
    initialValues: {
      'target': RowAction.idSource,
      'item': 'item_id',
      ...extraInitialValues,
    },
    whenNone: whenNone,
    labels: labels,
  );

  Map<String, Object?> toJson() => {
    'side': name,
    'detailEntityKey': detailEntityKey,
  };
}
