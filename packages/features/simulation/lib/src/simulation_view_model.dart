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
enum SimulationInputError { noItem, badQuantity, noDue, noCustomer, mixedCustomers, noResult, badSettings }

class SimulationInputException implements Exception {
  const SimulationInputException(this.kind);
  final SimulationInputError kind;
  @override
  String toString() => 'SimulationInputException(${kind.name})';
}

/// 生産シミュレーションの ViewModel。条件は DB から 1 回読み、候補・設定を変えての再計算は
/// 読み込んだ条件の上で行う(通信しない。決定的なので、同じ入力は同じ結果)。
class SimulationViewModel extends ViewModel {
  SimulationViewModel({required this.gateway, this.horizonDays = 365, this.canManage = false}) {
    reload = ViewAction(_load);
    run = ViewAction.sync(_compute);
    mrpPreview = ViewAction(_runMrp);
    save = ViewAction(_save, canRun: () => result != null);
    refreshHistory = ViewAction(_loadHistory);
    registerQuotation = ViewAction(_registerQuotation, canRun: () => result != null);
    refreshQuotations = ViewAction(_loadQuotations);
    loadSettings = ViewAction(_loadSettings);
    saveSettings = ViewAction(_saveSettings, canRun: () => canManage);
  }

  final ISimulationGateway gateway;

  /// 設定(DB)を書き換えられるか(管理者だけ)。
  final bool canManage;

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

  /// 設定(`info_app.settings` の `simulation` の節)の編集。読み書きは全体の JSON で、この節だけを差し替える。
  late final ViewAction loadSettings;
  late final ViewAction saveSettings;
  Map<String, Object?> _settingsAll = {};
  Map<String, Object?> settingsDraft = {};

  /// 数値の設定(未入力は null)。
  double? settingNum(String key) {
    final v = settingsDraft[key];
    return v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
  }

  /// 数値の設定を入れる(空は消す。数でない文字は、そのまま持って保存のときに止める)。
  void setSettingNum(String key, String text) {
    final t = text.trim();
    if (t.isEmpty) {
      settingsDraft.remove(key);
    } else {
      settingsDraft[key] = num.tryParse(t) ?? t;
    }
  }

  bool settingFlag(String key, {bool defaultValue = false}) {
    final v = settingsDraft[key];
    return v is bool ? v : defaultValue;
  }

  void setSettingFlag(String key, bool value) {
    settingsDraft[key] = value;
    notifyListeners();
  }

  String? settingText(String key) {
    final v = settingsDraft[key];
    return v is String ? v : null;
  }

  void setSettingText(String key, String? value) {
    if (value == null || value.isEmpty) {
      settingsDraft.remove(key);
    } else {
      settingsDraft[key] = value;
    }
    notifyListeners();
  }

  /// これから来る受注の型(`futureOrderTemplate`)の値。
  Object? templateValue(String key) {
    final t = settingsDraft['futureOrderTemplate'];
    return t is Map ? t[key] : null;
  }

  void setTemplateValue(String key, Object? value) {
    final t = settingsDraft['futureOrderTemplate'];
    final m = t is Map ? Map<String, Object?>.from(t) : <String, Object?>{};
    if (value == null || (value is String && value.trim().isEmpty)) {
      m.remove(key);
    } else if (key == 'item_id') {
      m[key] = value;
    } else {
      m[key] = value is String ? (num.tryParse(value.trim()) ?? value) : value;
    }
    if (m.isEmpty) {
      settingsDraft.remove('futureOrderTemplate');
    } else {
      settingsDraft['futureOrderTemplate'] = m;
    }
  }
  DateTime? validUntil;
  bool submitQuotation = false;
  List<QuotationRow> quotations = const [];
  String? lastOrderNumber;

  /// 改訂元の見積(改訂の候補を読み込んだあと、登録するまで)。
  QuotationRow? reviseOf;

  /// 開いている見積の明細(見積の ID → 明細)。
  final Map<String, List<QuotationDetailRow>> quotationDetails = {};

  /// 保存のときの備考。
  String? remarks;
  List<SavedRun> history = const [];

  Map<String, Object?>? _snapshot;
  List<({String id, String code})> items = const [];
  List<CustomerOption> customers = const [];

  /// 品目のコード(分からないときは ID の先頭)。
  String itemCode(String id) {
    for (final i in items) {
      if (i.id == id) return i.code;
    }
    return id.length > 8 ? id.substring(0, 8) : id;
  }

  /// 顧客の表示(「コード 名称」。分からないときは ID の先頭)。
  String customerLabel(String? id) {
    if (id == null || id.isEmpty) return '';
    for (final c in customers) {
      if (c.id == id) return c.label;
    }
    return id.length > 8 ? id.substring(0, 8) : id;
  }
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
    // 顧客の名称。取れなくても、受注の顧客の ID で計算・選択はできる
    try {
      customers = await gateway.listCustomers();
    } on Object {
      customers = const [];
    }
    if (customers.isEmpty) {
      final c = <String>{};
      customers = [
        for (final r in _rows(snap['open_order']))
          if (r['customer_id'] is String && c.add(r['customer_id'] as String))
            CustomerOption(id: r['customer_id'] as String, code: (r['customer_id'] as String).substring(0, 8))
      ];
    }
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

  Future<void> _loadSettings() async {
    final all = await runBusy(gateway.loadSettings);
    if (all == null) return;
    _settingsAll = all;
    final sim = all['simulation'];
    settingsDraft = sim is Map ? Map<String, Object?>.from(sim) : {};
    notifyListeners();
  }

  void _validateSettings() {
    for (final k in const ['transferHours', 'setupHours', 'overtimeHoursPerDay', 'repairHours', 'workers']) {
      final v = settingsDraft[k];
      if (v == null) continue;
      if (v is! num || v < 0) throw const SimulationInputException(SimulationInputError.badSettings);
    }
    final t = settingsDraft['futureOrderTemplate'];
    if (t is Map) {
      final q = t['quantity'];
      final o = t['due_offset_days'];
      if ((q != null && (q is! num || q <= 0)) || (o != null && o is! num)) {
        throw const SimulationInputException(SimulationInputError.badSettings);
      }
    }
  }

  Future<void> _saveSettings() async {
    _validateSettings();
    await gateway.saveSettings({..._settingsAll, 'simulation': settingsDraft});
    await _loadSettings();
    // 保存した設定で、条件を読み直して計算し直す
    await _load();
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
      parentId: reviseOf?.id,
    );
    reviseOf = null;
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

  /// 見積の明細を読む(開くとき)。
  Future<void> showQuotationDetails(String quotationId) async {
    final list = await runBusy(() => gateway.listQuotationDetails(quotationId));
    if (list == null) return;
    quotationDetails[quotationId] = list;
    notifyListeners();
  }

  /// 明細の表示を閉じる。
  void hideQuotationDetails(String quotationId) {
    quotationDetails.remove(quotationId);
    notifyListeners();
  }

  /// 失注の印を付ける・戻す。
  Future<void> setLost(String quotationId, bool lost) async {
    final ok = await runBusy(() async {
      await gateway.setQuotationLost(quotationId: quotationId, lost: lost);
      return true;
    });
    if (ok == null) return;
    await _loadQuotations();
  }

  /// 改訂: 見積の明細を候補に読み込む。計算し直して「見積を登録」を押すと、改訂元つきの新しい見積になる。
  Future<void> reviseQuotation(QuotationRow q) async {
    final list = await runBusy(() => gateway.listQuotationDetails(q.id));
    if (list == null || list.isEmpty) return;
    candidates
      ..clear()
      ..addAll([
        for (final d in list)
          CandidateInput(
            itemId: d.itemId,
            quantity: d.quantity,
            express: d.express,
            desiredDue: d.desiredDue,
            customerId: q.stakeholderId,
            unitPrice: d.unitPrice,
          ),
      ]);
    reviseOf = q;
    result = null;
    notifyListeners();
  }

  /// 改訂をやめる(候補はそのまま)。
  void cancelRevise() {
    reviseOf = null;
    notifyListeners();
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
