import 'scan_gateway.dart';
import 'scan_models.dart';

/// メモリ上のサンプルを持つ取得元(暫定)。プロトタイプ(`tools/open-design`の barcode)と同じ値。
/// 状態はこのインスタンスの中だけで更新する。
class InMemoryScanGateway implements IScanGateway {
  InMemoryScanGateway() {
    for (final t in _initial) {
      _targets[t.symbol] = t;
    }
  }

  final Map<String, ScanTarget> _targets = {};

  /// 登録・更新の記録(テストと確認用)。
  final List<String> journal = [];

  static const List<ScanTarget> _initial = [
    WorkOrderTarget(
      symbol: 'WO-2610-001',
      itemName: 'ユニットA',
      taskName: '組立',
      quantity: 100,
      doneQuantity: 0,
      unit: '台',
      state: WorkState.notStarted,
      operationsPlanId: 'plan-2610-001',
    ),
    WorkOrderTarget(
      symbol: 'WO-2610-002',
      itemName: 'ブラケット',
      taskName: '旋削',
      quantity: 200,
      doneQuantity: 80,
      unit: '個',
      state: WorkState.inProgress,
    ),
    WorkOrderTarget(
      symbol: 'WO-2610-003',
      itemName: 'シャフト',
      taskName: 'フライス',
      quantity: 50,
      doneQuantity: 50,
      unit: '本',
      state: WorkState.done,
    ),
    WorkOrderTarget(
      symbol: 'WO-2610-004',
      itemName: 'ユニットA 標準',
      taskName: '表面処理',
      quantity: 120,
      doneQuantity: 0,
      unit: '個',
      state: WorkState.notStarted,
      outsourced: true,
    ),
    SupplyTarget(
      symbol: 'SP-2610-001',
      itemName: '支給材 A',
      unit: '個',
      remaining: 40,
      held: 10,
    ),
    ShelfTarget(symbol: 'SH-M-01', name: '材料棚 M-1'),
    ShelfTarget(symbol: 'SH-M-01A', name: '材料棚 M-1 上段'),
    ShelfTarget(symbol: 'SH-A-01', name: '完成品棚 A-1'),
    ShelfTarget(symbol: 'SH-A-02', name: '完成品棚 A-2'),
    ShelfTarget(symbol: 'SH-R-01', name: '受入棚 R-1'),
    ShelfTarget(symbol: 'SH-X-01', name: '不良品棚 X-1', reject: true),
    PurchaseTarget(
      symbol: 'PO-2610-001-1',
      itemName: '丸棒 SS400',
      quantity: 200,
      receivedQuantity: 0,
      unit: '本',
    ),
    PurchaseTarget(
      symbol: 'PO-2610-002-1',
      itemName: 'ボルト M8×20',
      quantity: 5000,
      receivedQuantity: 1000,
      unit: '個',
    ),
    ItemTarget(symbol: 'IT-UNIT-A', name: 'ユニットA', unit: '台'),
    ItemTarget(symbol: 'IT-BRKT', name: 'ブラケット', unit: '個'),
    ItemTarget(symbol: 'IT-BAR', name: '丸棒 SS400', unit: '本'),
    EquipmentTarget(
      symbol: 'EQ-001',
      name: 'NC旋盤 1号機',
      checkItems: ['潤滑油量の確認', '異音・振動の確認', '安全装置の作動確認'],
    ),
  ];

  /// 棚が持っているアイテム(サンプル)。入れ子は [_nested](親の棚の symbol → 子の棚の symbol)。
  static const Map<String, List<HeldItem>> _holdings = {
    'SH-A-01': [HeldItem(itemName: 'ユニットA', quantity: 12, unit: '台')],
    'SH-A-02': [HeldItem(itemName: 'ブラケット', quantity: 30, unit: '個')],
    'SH-M-01': [HeldItem(itemName: 'ボルト M8×20', quantity: 800, unit: '個')],
    'SH-M-01A': [HeldItem(itemName: '丸棒 SS400', quantity: 25, unit: '本')],
    'SH-X-01': [HeldItem(itemName: 'ブラケット', quantity: 3, unit: '個')],
  };
  static const Map<String, List<String>> _nested = {
    'SH-M-01': ['SH-M-01A'],
  };

  ShelfContents _contents(ShelfTarget shelf) => ShelfContents(
    shelf: shelf,
    items: _holdings[shelf.symbol] ?? const [],
    children: [
      for (final child in _nested[shelf.symbol] ?? const <String>[])
        if (_targets[child] case final ShelfTarget c) _contents(c),
    ],
  );

  @override
  Future<ShelfContents?> contentsOf(ShelfTarget shelf) async => _contents(shelf);

  /// 合格: 同じ品目を持つ棚(不良品棚を除く)。不合格: 不良品棚。
  @override
  Future<List<ShelfRecommendation>> recommendShelves({
    required StockSource source,
    required bool rejected,
  }) async {
    final shelves = _targets.values.whereType<ShelfTarget>();
    if (rejected) {
      return [for (final s in shelves) if (s.reject) ShelfRecommendation(shelf: s, reject: true)];
    }
    return [
      for (final s in shelves)
        if (!s.reject)
          for (final h in _holdings[s.symbol] ?? const <HeldItem>[])
            if (h.itemName == source.itemName)
              ShelfRecommendation(shelf: s, heldQuantity: h.quantity, unit: h.unit),
    ];
  }

  /// 画面の見本として並べる symbol。
  List<String> get sampleSymbols => _targets.keys.toList();

  @override
  Future<ScanTarget?> find(String symbol, {SymbolKind? kind}) async =>
      _targets[symbol.trim().toUpperCase()];

  static const _operators = {
    'ST-TANAKA': OperatorTarget(symbol: 'ST-TANAKA', name: '田中 太郎'),
    'ST-SATO': OperatorTarget(symbol: 'ST-SATO', name: '佐藤 花子'),
  };

  /// サンプルは、論理削除された作業指示を持たない。
  @override
  Future<ReplacedWork?> findReplacedWork(String symbol) async => null;

  @override
  Future<OperatorTarget?> findOperator(String symbol) async =>
      _operators[symbol.trim().toUpperCase()];

  @override
  Future<void> startWork(WorkOrderTarget order, ShelfTarget shelf, int quantity) async {
    final current = _targets[order.symbol];
    if (current is WorkOrderTarget) {
      _targets[order.symbol] = _copy(current, state: WorkState.inProgress, takenQuantity: quantity);
    }
    journal.add('start ${order.symbol} <- ${shelf.symbol} x$quantity');
  }

  @override
  Future<void> registerResult({
    required StockSource source,
    required int passQuantity,
    ShelfTarget? passShelf,
    int failQuantity = 0,
    ShelfTarget? failShelf,
    RejectReason? failReason,
    ReturnReason? returnReason,
  }) async {
    final total = passQuantity + failQuantity;
    switch (source) {
      case WorkSource(:final order):
        final current = _targets[order.symbol];
        if (current is WorkOrderTarget) {
          final done = current.doneQuantity + total;
          _targets[order.symbol] = _copy(
            current,
            doneQuantity: done,
            state: done >= current.quantity ? WorkState.done : WorkState.inProgress,
            clearTaken: true,
          );
        }
      case PurchaseSource(:final purchase):
        final current = _targets[purchase.symbol];
        if (current is PurchaseTarget) {
          _targets[purchase.symbol] = PurchaseTarget(
            symbol: current.symbol,
            itemName: current.itemName,
            quantity: current.quantity,
            receivedQuantity: current.receivedQuantity + total,
            unit: current.unit,
          );
        }
      case ItemSource():
        break;
    }
    final parts = [
      if (passQuantity > 0) 'pass x$passQuantity -> ${passShelf?.symbol}',
      if (failQuantity > 0) 'fail x$failQuantity -> ${failShelf?.symbol} (${failReason?.name})',
      if (returnReason != null) 'return (${returnReason.name})',
    ];
    journal.add('result ${source.symbol} ${parts.join(' ')}');
  }

  @override
  Future<void> putAway({
    required StockSource source,
    required int quantity,
    required ShelfTarget shelf,
    RejectReason? reason,
  }) async {
    switch (source) {
      case WorkSource(:final order):
        final current = _targets[order.symbol];
        if (current is WorkOrderTarget) {
          final done = current.doneQuantity + quantity;
          _targets[order.symbol] = _copy(
            current,
            doneQuantity: done,
            state: done >= current.quantity
                ? WorkState.done
                : WorkState.inProgress,
          );
        }
      case PurchaseSource(:final purchase):
        final current = _targets[purchase.symbol];
        if (current is PurchaseTarget) {
          _targets[purchase.symbol] = PurchaseTarget(
            symbol: current.symbol,
            itemName: current.itemName,
            quantity: current.quantity,
            receivedQuantity: current.receivedQuantity + quantity,
            unit: current.unit,
          );
        }
      case ItemSource():
        break;
    }
    final why = reason == null ? '' : ' (${reason.name})';
    journal.add('put ${source.symbol} x$quantity -> ${shelf.symbol}$why');
  }

  @override
  Future<void> registerSupply(
    SupplyTarget supply, {
    required int quantity,
    required bool receive,
    required bool hold,
  }) async {
    final current = _targets[supply.symbol];
    if (current is SupplyTarget) {
      _targets[supply.symbol] = SupplyTarget(
        symbol: current.symbol,
        itemName: current.itemName,
        unit: current.unit,
        remaining: receive ? current.remaining - quantity : current.remaining,
        held: receive
            ? current.held + quantity
            : (hold ? current.held : current.held - quantity),
      );
    }
    journal.add('supply ${supply.symbol} x$quantity receive=$receive hold=$hold');
  }

  @override
  Future<void> recordInspection(
    EquipmentTarget equipment,
    List<InspectionResult> results,
  ) async {
    journal.add(
      'inspect ${equipment.symbol} ${results.map((r) => r.name).join(',')}',
    );
  }

  WorkOrderTarget _copy(
    WorkOrderTarget o, {
    int? doneQuantity,
    WorkState? state,
    int? takenQuantity,
    bool clearTaken = false,
  }) => WorkOrderTarget(
    symbol: o.symbol,
    itemName: o.itemName,
    taskName: o.taskName,
    quantity: o.quantity,
    doneQuantity: doneQuantity ?? o.doneQuantity,
    unit: o.unit,
    state: state ?? o.state,
    outsourced: o.outsourced,
    operationsPlanId: o.operationsPlanId,
    takenQuantity: clearTaken ? null : (takenQuantity ?? o.takenQuantity),
  );
}
