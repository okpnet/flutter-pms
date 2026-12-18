import 'package:factory_sim/factory_sim.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'simulation_gateway.dart';

/// 候補の注文の入力 1 件。
class CandidateInput {
  CandidateInput({
    required this.itemId,
    this.quantity = 1,
    this.express = false,
    this.desiredDue,
    this.customerId,
    this.unitPrice,
  });

  String itemId;
  double quantity;
  bool express;
  DateTime? desiredDue;

  /// MRP の事前検証・見積で使う顧客(納期調整の計算には使わない)。
  String? customerId;

  /// 見積の単価(未入力は、単価の無い明細になり、受注にできない)。
  double? unitPrice;

  Map<String, Object?> toSnapshot() => {
        'item_id': itemId,
        'quantity': quantity,
        'express': express,
        if (desiredDue != null) 'desired_due': desiredDue!.toIso8601String(),
      };
}

/// MRP の事前検証の要約(件数だけ。表示の文字は画面)。
class MrpPreviewSummary {
  const MrpPreviewSummary({
    required this.suggestions,
    required this.peggings,
    required this.loads,
    required this.rolledBack,
  });
  final int suggestions;
  final int peggings;
  final int loads;
  final bool rolledBack;
}

/// 入力の不備(画面が固定ラベル `sim.error.<名前>` にする)。
enum SimulationInputError { noItem, badQuantity, noDue, noCustomer, mixedCustomers, noResult }

class SimulationInputException implements Exception {
  const SimulationInputException(this.kind);
  final SimulationInputError kind;
  @override
  String toString() => 'SimulationInputException(${kind.name})';
}

/// 生産シミュレーションの ViewModel。条件は DB から 1 回読み、候補・設定を変えての再計算は
/// 読み込んだ条件の上で行う(通信しない。決定的なので、同じ入力は同じ結果)。
class SimulationViewModel extends ViewModel {
  SimulationViewModel({required this.gateway, this.horizonDays = 365}) {
    reload = ViewAction(_load);
    run = ViewAction.sync(_compute);
    mrpPreview = ViewAction(_runMrp);
    save = ViewAction(_save, canRun: () => result != null);
    refreshHistory = ViewAction(_loadHistory);
    registerQuotation = ViewAction(_registerQuotation, canRun: () => result != null);
    refreshQuotations = ViewAction(_loadQuotations);
  }

  final ISimulationGateway gateway;

  /// 期間(日)。変えたら [reload] で読み直す。
  int horizonDays;
  Granularity granularity = Granularity.week;
  String? equipmentId;

  /// 設定の入力(null・空は未入力)。DB の設定(`simulation`)を上書きする。
  double? transferHours;
  double? setupHours;
  double? overtimeHoursPerDay;
  int? workers;
  SupplierDelayMode supplierDelay = SupplierDelayMode.none;
  bool useDefectRate = false;

  final List<CandidateInput> candidates = [];

  late final ViewAction reload;
  late final ViewAction run;
  late final ViewAction mrpPreview;

  /// 結果の保存(追記のみ)と、保存した結果の一覧の読み直し。
  late final ViewAction save;
  late final ViewAction refreshHistory;

  /// 見積(候補から作る)の登録と一覧。`quotation_register` は追記のみ、受注への変換は `quotation_to_order`。
  late final ViewAction registerQuotation;
  late final ViewAction refreshQuotations;
  DateTime? validUntil;
  bool submitQuotation = false;
  List<QuotationRow> quotations = const [];
  String? lastOrderNumber;

  /// 保存のときの備考。
  String? remarks;
  List<SavedRun> history = const [];

  Map<String, Object?>? _snapshot;
  List<({String id, String code})> items = const [];
  List<({String id, String? label})> customers = const [];
  List<({String id, String code})> equipments = const [];

  /// 候補なしの結果(基準)と、候補ありの結果。
  SimulationResult? baseline;
  SimulationResult? result;
  MrpPreviewSummary? mrpSummary;

  bool get loaded => _snapshot != null;

  Future<void> _load() async {
    final snap = await runBusy(() => gateway.snapshot(horizonDays: horizonDays));
    if (snap == null) return;
    _snapshot = snap;
    final seen = <String>{};
    items = [
      for (final r in _rows(snap['item_route']))
        if (r['item_id'] is String && seen.add(r['item_id'] as String))
          (id: r['item_id'] as String, code: '${r['item_code'] ?? r['item_id']}')
    ]..sort((a, b) => a.code.compareTo(b.code));
    final c = <String>{};
    customers = [
      for (final r in _rows(snap['open_order']))
        if (r['customer_id'] is String && c.add(r['customer_id'] as String))
          (id: r['customer_id'] as String, label: null)
    ];
    equipments = [
      for (final r in _rows(snap['equipment']))
        if (r['equipment_id'] is String)
          (id: r['equipment_id'] as String, code: '${r['equipment_code'] ?? r['equipment_id']}')
    ];
    _compute();
  }

  void addCandidate() {
    if (items.isEmpty) return;
    candidates.add(CandidateInput(itemId: items.first.id, customerId: customers.firstOrNull?.id));
    notifyListeners();
  }

  void removeCandidate(int index) {
    if (index < 0 || index >= candidates.length) return;
    candidates.removeAt(index);
    notifyListeners();
  }

  /// 画面の入力の変更を知らせる(再計算は [run])。
  void touched() => notifyListeners();

  SimulationSettings _settings() {
    final base = _snapshot?['settings'];
    final merged = <String, Object?>{
      if (base is Map) ...Map<String, Object?>.from(base),
      if (transferHours != null) 'transferHours': transferHours,
      if (setupHours != null) 'setupHours': setupHours,
      if (overtimeHoursPerDay != null) 'overtimeHoursPerDay': overtimeHoursPerDay,
      if (workers != null) 'workers': workers,
      'supplierDelay': supplierDelay.name,
      if (useDefectRate) 'useDefectRate': true,
    };
    return SimulationSettings.fromJson(merged);
  }

  void _validate() {
    for (final c in candidates) {
      if (c.itemId.isEmpty) throw const SimulationInputException(SimulationInputError.noItem);
      if (c.quantity <= 0) throw const SimulationInputException(SimulationInputError.badQuantity);
    }
  }

  void _compute() {
    final snap = _snapshot;
    if (snap == null) return;
    _validate();
    final s = _settings();
    baseline = FactorySimulator({...snap, 'candidate': const []}, settings: s).run();
    result = FactorySimulator({
      ...snap,
      'candidate': [for (final c in candidates) c.toSnapshot()],
    }, settings: s)
        .run();
    notifyListeners();
  }

  Future<void> _save() async {
    final snap = _snapshot;
    final r = result;
    if (snap == null || r == null) return;
    final cands = r.candidates;
    final base = snap['settings'];
    await gateway.saveRun(
      snapshot: {
        ...snap,
        'candidate': [for (final c in candidates) c.toSnapshot()],
        'settings': {
          if (base is Map) ...Map<String, Object?>.from(base),
          ..._settings().toJson(),
        },
      },
      result: {
        'trials': 1,
        if (cands.isNotEmpty)
          'answer_due': cands
              .map((j) => j.completionAt)
              .reduce((a, b) => a.isAfter(b) ? a : b)
              .toIso8601String(),
        'summary': {
          'jobs': r.jobs.length,
          'late': r.jobs.where((j) => j.isLate).length,
          'candidates': cands.length,
          'assumptions_missing_input': r.assumptions.where((a) => a.missingInput).length,
        },
        'jobs': [for (final j in r.jobs) j.toJson()],
      },
      remarks: (remarks == null || remarks!.isEmpty) ? null : remarks,
    );
    await _loadHistory();
  }

  Future<void> _loadHistory() async {
    final list = await runBusy(gateway.listRuns);
    if (list == null) return;
    history = list;
    notifyListeners();
  }

  /// 候補から見積を作る。明細の回答納期は、シミュレーションの完了日(計算し直してから登録する)。
  Future<void> _registerQuotation() async {
    final r = result;
    if (r == null) throw const SimulationInputException(SimulationInputError.noResult);
    if (candidates.isEmpty) throw const SimulationInputException(SimulationInputError.noItem);
    final customers = {for (final c in candidates) c.customerId};
    if (customers.contains(null)) throw const SimulationInputException(SimulationInputError.noCustomer);
    if (customers.length > 1) throw const SimulationInputException(SimulationInputError.mixedCustomers);
    final done = r.candidates;
    await gateway.registerQuotation(
      customerId: candidates.first.customerId!,
      details: [
        for (var i = 0; i < candidates.length; i++)
          {
            'item_id': candidates[i].itemId,
            'quantity': candidates[i].quantity,
            if (candidates[i].unitPrice != null) 'unit_price': candidates[i].unitPrice,
            'express': candidates[i].express,
            if (candidates[i].desiredDue != null) 'desired_due': candidates[i].desiredDue!.toIso8601String(),
            if (i < done.length) 'answer_due': done[i].completionAt.toIso8601String(),
          },
      ],
      validUntil: validUntil,
      submit: submitQuotation,
      remarks: (remarks == null || remarks!.isEmpty) ? null : remarks,
    );
    await _loadQuotations();
  }

  Future<void> _loadQuotations() async {
    final list = await runBusy(gateway.listQuotations);
    if (list == null) return;
    quotations = list;
    notifyListeners();
  }

  /// 見積を受注にする(見積の一覧から)。
  Future<void> orderFromQuotation(String quotationId, {String? orderNumber}) async {
    final n = await runBusy(() => gateway.quotationToOrder(quotationId: quotationId, orderNumber: orderNumber));
    if (n == null) return;
    lastOrderNumber = n;
    await _loadQuotations();
  }

  /// 候補を入れる前の、同じ受注の余裕日数(影響の比較用)。
  double? baselineSlackDays(String jobId) {
    for (final j in baseline?.jobs ?? const <JobResult>[]) {
      if (j.id == jobId) return j.slackDays;
    }
    return null;
  }

  Future<void> _runMrp() async {
    if (candidates.isEmpty) throw const SimulationInputException(SimulationInputError.noItem);
    final body = <Map<String, Object?>>[];
    for (final c in candidates) {
      if (c.customerId == null) throw const SimulationInputException(SimulationInputError.noCustomer);
      if (c.desiredDue == null) throw const SimulationInputException(SimulationInputError.noDue);
      body.add({
        'stakeholder_id': c.customerId,
        'item_id': c.itemId,
        'quantity': c.quantity,
        'deadline': c.desiredDue!.toIso8601String(),
      });
    }
    final out = await gateway.mrpPreview(candidates: body);
    int n(Object? v) => v is List ? v.length : 0;
    mrpSummary = MrpPreviewSummary(
      suggestions: n(out['suggestion']),
      peggings: n(out['pegging']),
      loads: n(out['load']),
      rolledBack: out['rolled_back'] == true,
    );
    notifyListeners();
  }

  /// 負荷のグラフ用(設備の指定は [equipmentId])。
  List<LoadBucket> get loadSeries =>
      result?.loadSeries(granularity, equipmentId: equipmentId) ?? const [];

  static List<Map> _rows(Object? v) => v is List ? [for (final e in v) if (e is Map) e] : <Map>[];
}
