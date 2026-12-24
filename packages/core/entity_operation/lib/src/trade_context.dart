import 'operation_failure.dart';
import 'trade_side.dart';

/// 明細の行から、操作の DB の関数に要る伝票・品目・相手先を引いた結果。
///
/// 受注側は 受注の id・顧客、発注側は 発注の id・仕入先(外注先)。
class TradeContext {
  const TradeContext({
    required this.headerId,
    required this.itemId,
    required this.stakeholderId,
  });

  /// 受注の id(受注側)・発注の id(発注側)。
  final String headerId;

  /// 明細の品目の id。
  final String itemId;

  /// 相手先(顧客・仕入先・外注先)の id。
  final String stakeholderId;

  Map<String, Object?> toJson() => {
    'headerId': headerId,
    'itemId': itemId,
    'stakeholderId': stakeholderId,
  };
}

/// 明細の id から [TradeContext] を引く取得元。受注側・発注側で、引き方(生成されたモデルの型)だけが違う。
///
/// 操作の機能(返品・支給)は、自分のモデルパッケージで、この 2 つのメソッドだけを実装する。
/// 見つからないときは、[OperationFailure](`OPR01`)を投げる([missing] を使う)。
///
/// パターン: Template Method([read] が側で振り分ける)・Strategy(側ごとの引き方)
abstract class TradeContextSource {
  const TradeContextSource();

  /// 受注明細から。
  Future<TradeContext> readOrder(String orderDetailId);

  /// 発注明細から。
  Future<TradeContext> readPurchase(String purchaseDetailId);

  /// [side] の明細 [detailId] から引く。
  Future<TradeContext> read(TradeSide side, String detailId) => switch (side) {
    TradeSide.order => readOrder(detailId),
    TradeSide.purchase => readPurchase(detailId),
  };

  /// 見つからないときの失敗(`OPR01`)。
  static OperationFailure missing(String id) =>
      OperationFailure('OPR01', '明細または伝票が見つかりません ($id)');
}
