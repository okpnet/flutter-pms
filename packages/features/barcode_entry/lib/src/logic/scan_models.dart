import '../barcode_code.dart';

/// 読み込んだ symbol の種類。
enum SymbolKind { work, shelf, purchase, item, equipment, supply, staff }

/// バーコードのコードが表すメニューの種類に対応する、対象の種類。
extension BarcodeCodeKind on BarcodeCode {
  SymbolKind get kind => switch (this) {
    BarcodeCode.work => SymbolKind.work,
    BarcodeCode.receive => SymbolKind.purchase,
    BarcodeCode.shelfMove || BarcodeCode.container => SymbolKind.shelf,
    BarcodeCode.equipment => SymbolKind.equipment,
    BarcodeCode.item => SymbolKind.item,
    BarcodeCode.supply => SymbolKind.supply,
    BarcodeCode.operator => SymbolKind.staff,
  };
}

/// 読み込みの入口で選ぶ種類(モード)。選ぶとその種類の symbol だけを受け付ける。
enum ScanMode {
  work(SymbolKind.work),
  receive(SymbolKind.purchase),
  shelf(SymbolKind.shelf),
  equipment(SymbolKind.equipment),
  supply(SymbolKind.supply);

  const ScanMode(this.accepts);

  final SymbolKind accepts;
}

/// symbol から引いた対象。
sealed class ScanTarget {
  const ScanTarget();

  SymbolKind get kind;

  /// symbol(設備はコード)。
  String get symbol;
}

/// 作業指示の状態。
enum WorkState { notStarted, inProgress, done }

/// 変更・取消で無くなった作業指示(論理削除された作業指示)。作業指示書を印刷したあとに、作業指示が変わったことを警告する。
final class ReplacedWork {
  const ReplacedWork({required this.symbol, required this.taskName, required this.planCancelled, this.currentTasks = const []});

  final String symbol;
  final String taskName;

  /// 生産ごと取り消された(false は、作業指示の変更で無くなった)。
  final bool planCancelled;

  /// いまの作業指示の作業名(工程順)。生産が取り消されたときは空。
  final List<String> currentTasks;
}

/// 製造/委託品の作業指示(工程)。
final class WorkOrderTarget extends ScanTarget {
  const WorkOrderTarget({
    required this.symbol,
    required this.itemName,
    required this.taskName,
    required this.quantity,
    required this.doneQuantity,
    required this.unit,
    required this.state,
    this.outsourced = false,
    this.stopped = false,
    this.closed = false,
    this.skipped = false,
    this.skippedSymbols = '',
    this.operationsPlanId,
    this.takenQuantity,
  });

  @override
  final String symbol;
  final String itemName;
  final String taskName;
  final int quantity;
  final int doneQuantity;
  final String unit;
  final WorkState state;
  final bool outsourced;

  /// 停止中・終わっている(打ち切り・キャンセル)。実績を登録できない。
  final bool stopped;
  final bool closed;

  /// 前の工程に実績が無いまま進めている(警告だけ。登録は止めない)。
  final bool skipped;
  final String skippedSymbols;

  /// この作業指示が属する生産計画の id(実績登録の画面を開く)。分からないときは null。
  final String? operationsPlanId;

  /// 実施中の作業実績で、コンテナから取り出した数量。終了で登録できる完了数量(合格 + 不合格)の上限。
  /// 分からないとき(取得元が持たない)は null で、残り数量を上限にする。
  final int? takenQuantity;

  /// 終了で登録できる数量の上限。
  int get finishLimit => takenQuantity ?? remaining;

  bool get blocked => stopped || closed;

  int get remaining => quantity > doneQuantity ? quantity - doneQuantity : 0;

  @override
  SymbolKind get kind => SymbolKind.work;
}

/// 担当者(読み取り対象。作業の担当として記録する人。画面案 6.4)。
final class OperatorTarget {
  const OperatorTarget({required this.symbol, required this.name});

  final String symbol;
  final String name;
}

/// 棚。
final class ShelfTarget extends ScanTarget {
  const ShelfTarget({required this.symbol, required this.name, this.reject = false});

  @override
  final String symbol;
  final String name;

  /// 不良品棚か(不合格品を入れる棚。おすすめの判定に使う。名前や symbol で判定しない)。
  final bool reject;

  @override
  SymbolKind get kind => SymbolKind.shelf;
}

/// 棚が持っているアイテム 1 件(品目・数量)。
final class HeldItem {
  const HeldItem({required this.itemName, required this.quantity, required this.unit});

  final String itemName;
  final int quantity;
  final String unit;
}

/// 入庫先のおすすめ 1 件と、その根拠。根拠は状態の enum ではなく、値で持つ
/// (同じ品目の保有数量 [heldQuantity]・不良品棚か [reject])。
final class ShelfRecommendation {
  const ShelfRecommendation({
    required this.shelf,
    this.heldQuantity = 0,
    this.unit = '',
    this.reject = false,
  });

  final ShelfTarget shelf;

  /// 同じ品目がすでに入っている数量(0 は入っていない)。
  final int heldQuantity;
  final String unit;

  /// 不良品棚だから(不合格のおすすめ)。
  final bool reject;
}

/// 棚(コンテナ)の中身。持っているアイテムと、入れ子の子の棚(再帰)。
final class ShelfContents {
  const ShelfContents({required this.shelf, this.items = const [], this.children = const []});

  final ShelfTarget shelf;
  final List<HeldItem> items;
  final List<ShelfContents> children;

  /// 入れ子を含むアイテムの数。
  int get totalItems => items.length + children.fold(0, (n, c) => n + c.totalItems);
}

/// 購入品(発注明細)。
final class PurchaseTarget extends ScanTarget {
  const PurchaseTarget({
    required this.symbol,
    required this.itemName,
    required this.quantity,
    required this.receivedQuantity,
    required this.unit,
    this.stopped = false,
    this.closed = false,
    this.skipped = false,
    this.skippedSymbols = '',
  });

  @override
  final String symbol;
  final String itemName;
  final int quantity;
  final int receivedQuantity;
  final String unit;

  /// 停止中・全部キャンセル済み。受け入れを登録できない。
  final bool stopped;
  final bool closed;
  final bool skipped;
  final String skippedSymbols;

  bool get blocked => stopped || closed;

  int get remaining =>
      quantity > receivedQuantity ? quantity - receivedQuantity : 0;

  @override
  SymbolKind get kind => SymbolKind.purchase;
}

/// 製品/購入品(棚移動で棚へ入れるもの)。
final class ItemTarget extends ScanTarget {
  const ItemTarget({
    required this.symbol,
    required this.name,
    required this.unit,
  });

  @override
  final String symbol;
  final String name;
  final String unit;

  @override
  SymbolKind get kind => SymbolKind.item;
}

/// 設備。点検項目ごとに結果を記録する。
final class EquipmentTarget extends ScanTarget {
  const EquipmentTarget({
    required this.symbol,
    required this.name,
    required this.checkItems,
  });

  /// 設備コード。
  @override
  final String symbol;
  final String name;

  /// 点検項目の名称。
  final List<String> checkItems;

  @override
  SymbolKind get kind => SymbolKind.equipment;
}

/// 支給(顧客支給の受け入れ・検品の対象)。支給明細の symbol。
///
/// 数量は、画面で計算せず取得元(`v_supply_detail_balance`)の値をそのまま持つ。
final class SupplyTarget extends ScanTarget {
  const SupplyTarget({
    required this.symbol,
    required this.itemName,
    required this.unit,
    required this.remaining,
    required this.held,
  });

  @override
  final String symbol;
  final String itemName;
  final String unit;

  /// 未受入の数量(予定 − 受け入れ済み)。
  final int remaining;

  /// 仮止め中(受け入れて、検品が済んでいない)の数量。
  final int held;

  @override
  SymbolKind get kind => SymbolKind.supply;
}

/// 点検の結果。
enum InspectionResult { pass, fail, recheck }

/// 不合格の理由。
enum RejectReason { dimension, appearance, material, shortage, other }

/// 作業の終了で、完了が取り出しより少ない差(コンテナへ返す)の理由。選ぶ値(DB の状態ではない)。
enum ReturnReason { overDay, handover, setup, other }

/// 数量を入れる元(入庫の元)。
sealed class StockSource {
  const StockSource();

  String get symbol;

  /// 入れる品目の名称(同じ品目の棚のおすすめに使う)。
  String get itemName;
}

/// 作業指示の完了数量。
final class WorkSource extends StockSource {
  const WorkSource(this.order);
  final WorkOrderTarget order;

  @override
  String get symbol => order.symbol;

  @override
  String get itemName => order.itemName;
}

/// 購入品の受入数量。
final class PurchaseSource extends StockSource {
  const PurchaseSource(this.purchase);
  final PurchaseTarget purchase;

  @override
  String get symbol => purchase.symbol;

  @override
  String get itemName => purchase.itemName;
}

/// 棚へ入れる製品/購入品。
final class ItemSource extends StockSource {
  const ItemSource(this.item);
  final ItemTarget item;

  @override
  String get symbol => item.symbol;

  @override
  String get itemName => item.name;
}
