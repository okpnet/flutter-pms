/// 仕入先の遅れの見込み方。
enum SupplierDelayMode {
  /// 遅れを考えない。
  none,

  /// 遅れた割合 × 平均の遅れ日数(確定値)を足す。
  expected,

  /// 遅れたときの平均の遅れ日数を足す(保守的)。
  mean,
}

/// 将来の受注の 1 件ぶんの型(週ごとの到着の件数に応じて、確定値の受注として足す)。
class FutureOrderTemplate {
  const FutureOrderTemplate({
    required this.itemId,
    required this.quantity,
    required this.dueOffsetDays,
  });

  final String itemId;
  final double quantity;

  /// 到着の週の始まりから納期までの日数。
  final double dueOffsetDays;

  static FutureOrderTemplate? tryParse(Object? json) {
    if (json is! Map) return null;
    final item = json['item_id'] ?? json['itemId'];
    final qty = _num(json['quantity']);
    final offset = _num(json['due_offset_days'] ?? json['dueOffsetDays']);
    if (item is! String || qty == null || qty <= 0 || offset == null) {
      return null;
    }
    return FutureOrderTemplate(
        itemId: item, quantity: qty, dueOffsetDays: offset);
  }
}

/// シミュレーションの設定(`info_app.settings` の `simulation`)。
///
/// DB に無い条件は、ここで入力する。入力が無いときは既定値で計算し、
/// 結果の「モデルの前提」に使った値と入力が足りないことを出す。
class SimulationSettings {
  const SimulationSettings({
    this.transferHours,
    this.workers,
    this.setupHours,
    this.equipmentFailure = false,
    this.repairHours,
    this.supplierDelay = SupplierDelayMode.none,
    this.useDefectRate = false,
    this.useCalibration = true,
    this.useFutureOrders = false,
    this.futureOrderTemplate,
    this.overtimeHoursPerDay,
  });

  /// 工程間・出荷までの移動時間(全体で 1 つ)。null は未入力(0 で計算)。
  final double? transferHours;

  /// 同時に動ける作業者の上限。null は制限なし。
  final int? workers;

  /// 1 回の作業の前の段取り替えの時間。null は未入力(0 で計算)。
  final double? setupHours;

  /// 設備の故障を稼働時間の減りとして見込むか(`repairHours` が必要)。
  final bool equipmentFailure;

  /// 故障 1 件あたりの修理時間。
  final double? repairHours;

  final SupplierDelayMode supplierDelay;

  /// 不良率を作業時間に見込むか(1 ÷ (1 − 不良率))。
  final bool useDefectRate;

  /// 標準時間を実績の比で補正するか。
  final bool useCalibration;

  /// これから来る受注を足すか(`futureOrderTemplate` が必要)。
  final bool useFutureOrders;

  final FutureOrderTemplate? futureOrderTemplate;

  /// 1 日あたりの追加の稼働時間(残業)。null は 0。
  final double? overtimeHoursPerDay;

  factory SimulationSettings.fromJson(Object? json) {
    if (json is! Map) return const SimulationSettings();
    final w = _num(json['workers']);
    return SimulationSettings(
      transferHours: _num(json['transferHours']),
      workers: (w == null || w < 1) ? null : w.floor(),
      setupHours: _num(json['setupHours']),
      equipmentFailure: json['equipmentFailure'] == true,
      repairHours: _num(json['repairHours']),
      supplierDelay: switch (json['supplierDelay']) {
        'expected' => SupplierDelayMode.expected,
        'mean' => SupplierDelayMode.mean,
        _ => SupplierDelayMode.none,
      },
      useDefectRate: json['useDefectRate'] == true,
      useCalibration: json['useCalibration'] != false,
      useFutureOrders: json['useFutureOrders'] == true,
      futureOrderTemplate:
          FutureOrderTemplate.tryParse(json['futureOrderTemplate']),
      overtimeHoursPerDay: _num(json['overtimeHoursPerDay']),
    );
  }

  Map<String, Object?> toJson() => {
        'transferHours': transferHours,
        'workers': workers,
        'setupHours': setupHours,
        'equipmentFailure': equipmentFailure,
        'repairHours': repairHours,
        'supplierDelay': supplierDelay.name,
        'useDefectRate': useDefectRate,
        'useCalibration': useCalibration,
        'useFutureOrders': useFutureOrders,
        'overtimeHoursPerDay': overtimeHoursPerDay,
      };
}

double? _num(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}
