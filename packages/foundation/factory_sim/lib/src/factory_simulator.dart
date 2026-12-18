import 'sim_result.dart';
import 'sim_settings.dart';

/// 決定的な有限能力の前進スケジューリング(Strategy ではなく、1 つの計算方法)。
///
/// 入力は `simulation_snapshot` の JSON だけ。乱数・現在時刻・並びの揺れは使わない。
/// 同じ入力なら必ず同じ結果になる。同順位は ID(文字列)の昇順で決める。
///
/// - 受注を「特急 → 納期の早い順 → ID」で並べ、1 件ずつ資源を取っていく
///   (設備は 1 度に 1 ロット。後から来る受注が空きに入り込むことはしない)。
/// - 部品表を下から展開し、在庫 → 入荷予定 → 自社生産(工程があるとき)→ 購入の順に充てる。
/// - 工程の時間は、標準時間(生産計画 1 件の全数量あたり)× 実績の比(設定で選ぶ)。
class FactorySimulator {
  FactorySimulator(Map<String, Object?> snapshot,
      {SimulationSettings? settings})
      : _snap = snapshot,
        settings = settings ??
            SimulationSettings.fromJson(snapshot['settings']);

  final Map<String, Object?> _snap;
  final SimulationSettings settings;

  late DateTime _now;
  final Map<String, _Calendar> _cal = {};
  final Map<String, List<_Step>> _routes = {};
  final Map<String, List<_Bom>> _bom = {};
  final Map<String, List<_Supplier>> _suppliers = {};
  final Map<String, double> _stock = {};
  final Map<String, List<_Inbound>> _inbound = {};
  final Map<String, double> _ratio = {};
  final Map<String, double> _defect = {};
  final Map<String, ({double rate, double days})> _supplierLate = {};
  final Map<String, double> _failureFactor = {};
  final Map<String, DateTime> _eqFree = {};
  final List<DateTime> _workerFree = [];
  final List<LoadSegment> _segments = [];
  final Map<String, Assumption> _assumptions = {};
  bool _beyond = false;

  SimulationResult run() {
    _load();
    final jobs = _buildJobs()..sort(_compareJobs);
    final results = <JobResult>[];
    for (final j in jobs) {
      _beyond = false;
      final s = _need(j.itemId, j.quantity, 0, <String>{});
      results.add(JobResult(
        id: j.id,
        label: j.label,
        itemId: j.itemId,
        quantity: j.quantity,
        dueAt: j.dueAt,
        completionAt: s.end,
        express: j.express,
        isCandidate: j.isCandidate,
        isForecast: j.isForecast,
        unfinished: _beyond || s.unfinished,
        criticalPath: s.path,
      ));
    }
    _addSettingAssumptions();
    return SimulationResult(
      startedAt: _now,
      jobs: results,
      assumptions: _assumptions.values.toList(),
      segments: _segments,
      windows: {
        for (final e in _cal.entries) e.key: e.value.windows,
      },
    );
  }

  // ───────────── 入力の読み込み ─────────────

  void _load() {
    final overtime = settings.overtimeHoursPerDay ?? 0;
    final dayRows = _list('equipment_day');
    for (final r in dayRows) {
      final id = _str(r['equipment_id']);
      if (id == null || r['holiday'] == true) continue;
      final hours = _num(r['work_hours']) ?? 0;
      if (hours <= 0) continue;
      final date = _date(r['work_date']);
      if (date == null) continue;
      final start = date.add(_time(r['start_time']));
      final end = start.add(_hours(hours + overtime));
      _cal.putIfAbsent(id, () => _Calendar()).add(start, end, hours);
    }
    for (final c in _cal.values) {
      c.sort();
    }
    final gen = _snap['generated_at'];
    final wall = gen is String ? _wall(gen) : null;
    DateTime? first;
    for (final c in _cal.values) {
      if (c.windows.isEmpty) continue;
      final s = c.windows.first.$1;
      if (first == null || s.isBefore(first)) first = s;
    }
    _now = wall ?? first ?? DateTime.utc(2000);
    for (final id in _cal.keys) {
      _eqFree[id] = _now;
    }

    for (final r in _list('item_route')) {
      final item = _str(r['item_id']);
      if (item == null) continue;
      _routes.putIfAbsent(item, () => []).add(_Step(
            sequence: (_num(r['sequence']) ?? 0).toInt(),
            taskId: _str(r['task_id']) ?? '',
            hours: _num(r['standard_hours']) ?? 0,
            equipmentIds: [
              for (final e in (r['equipment_ids'] as List? ?? const []))
                if (e is String) e
            ]..sort(),
            outsourceable: r['outsourceable'] == true,
            fullyOutsourced: r['fully_outsourced'] == true,
            outsourceHours: _num(r['outsource_delivery_hours']),
          ));
    }
    for (final l in _routes.values) {
      l.sort((a, b) => a.sequence.compareTo(b.sequence));
    }
    for (final r in _list('item_bom')) {
      final p = _str(r['parent_item_id']);
      final c = _str(r['child_item_id']);
      if (p == null || c == null) continue;
      _bom.putIfAbsent(p, () => []).add(_Bom(c, _num(r['quantity']) ?? 1));
    }
    for (final l in _bom.values) {
      l.sort((a, b) => a.childId.compareTo(b.childId));
    }
    for (final r in _list('item_supplier')) {
      final item = _str(r['item_id']);
      if (item == null) continue;
      _suppliers.putIfAbsent(item, () => []).add(_Supplier(
            id: _str(r['supplier_id']) ?? '',
            priority: (_num(r['priority']) ?? 0).toInt(),
            leadHours:
                (_num(r['delivery_hours']) ?? 0) + (_num(r['inspection_hours']) ?? 0),
          ));
    }
    for (final l in _suppliers.values) {
      l.sort((a, b) {
        final c = a.priority.compareTo(b.priority);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    }
    for (final r in _list('wip')) {
      final item = _str(r['item_id']);
      if (item == null) continue;
      if (r['finished'] != true ||
          r['held'] == true ||
          r['external_owned'] == true) {
        continue;
      }
      _stock[item] = (_stock[item] ?? 0) + (_num(r['quantity']) ?? 0);
    }
    for (final r in _list('supply')) {
      final item = _str(r['item_id']);
      final due = r['due_at'] is String ? _wall(r['due_at'] as String) : null;
      if (item == null || due == null) continue;
      _inbound.putIfAbsent(item, () => []).add(_Inbound(
          _str(r['source_id']) ?? '', _num(r['quantity']) ?? 0, due));
    }
    for (final l in _inbound.values) {
      l.sort((a, b) {
        final c = a.due.compareTo(b.due);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    }
    final calib = _snap['calibration'];
    if (calib is Map) {
      for (final r in _listOf(calib['task'])) {
        final key = '${_str(r['item_id'])}|${_str(r['task_id'])}';
        final n = _num(r['record_count']) ?? 0;
        final m = _num(r['time_ratio_mean']);
        if (n > 0 && m != null && m > 0) _ratio[key] = m;
        final d = _num(r['defect_rate']);
        if (d != null && d > 0) _defect[key] = d;
      }
      for (final r in _listOf(calib['supplier'])) {
        final id = _str(r['supplier_id']);
        if (id == null) continue;
        _supplierLate[id] = (
          rate: _num(r['late_rate']) ?? 0,
          days: _num(r['late_days_mean']) ?? 0,
        );
      }
      if (settings.equipmentFailure) _loadFailure(calib);
    }
    final w = settings.workers;
    if (w != null) {
      for (var i = 0; i < w; i++) {
        _workerFree.add(_now);
      }
    }
  }

  void _loadFailure(Map calib) {
    final repair = settings.repairHours;
    if (repair == null || repair <= 0) return;
    for (final r in _listOf(calib['equipment'])) {
      final id = _str(r['equipment_id']);
      final cal = id == null ? null : _cal[id];
      if (id == null || cal == null) continue;
      final count = _num(r['complaint_count']) ?? 0;
      final days = _num(r['worked_days']) ?? 0;
      if (count <= 0 || days <= 0 || cal.dayCount == 0) continue;
      final avgHours = cal.totalHours / cal.dayCount;
      if (avgHours <= 0) continue;
      final lost = (count / days) * repair / avgHours;
      final cut = lost > 0.9 ? 0.9 : lost;
      _failureFactor[id] = 1 / (1 - cut);
    }
  }

  List<_Job> _buildJobs() {
    final jobs = <_Job>[];
    var skippedStop = 0;
    for (final r in _list('open_order')) {
      final item = _str(r['item_id']);
      if (item == null) continue;
      final qty = _num(r['open_quantity']) ?? 0;
      if (qty <= 0) {
        if (r['stop'] == true) skippedStop++;
        continue;
      }
      final id = _str(r['trans_order_detail_id']) ?? _str(r['symbol']) ?? '';
      jobs.add(_Job(
        id: id,
        label: _str(r['symbol']) ?? id,
        itemId: item,
        quantity: qty,
        dueAt: r['due_at'] is String ? _wall(r['due_at'] as String) : null,
      ));
    }
    if (skippedStop > 0) {
      _assume('停止中の受注明細 $skippedStop 件は凍結として扱い、計算に入れない');
    }
    final cands = _list('candidate');
    for (var i = 0; i < cands.length; i++) {
      final c = cands[i];
      final item = _str(c['item_id']);
      final qty = _num(c['quantity']) ?? 0;
      if (item == null || qty <= 0) continue;
      jobs.add(_Job(
        id: 'candidate-${i + 1}',
        label: '候補 ${i + 1}',
        itemId: item,
        quantity: qty,
        express: c['express'] == true,
        dueAt: c['desired_due'] is String
            ? _wall(c['desired_due'] as String)
            : null,
        isCandidate: true,
      ));
    }
    if (settings.useFutureOrders) _addForecast(jobs);
    return jobs;
  }

  void _addForecast(List<_Job> jobs) {
    final tpl = settings.futureOrderTemplate;
    if (tpl == null) {
      _assume('これから来る受注: 品目・数量・納期の入力(futureOrderTemplate)が無いため足していない',
          missing: true);
      return;
    }
    final calib = _snap['calibration'];
    final rows = calib is Map ? _listOf(calib['arrival']) : <Map>[];
    var total = 0.0;
    for (final r in rows) {
      total += _num(r['detail_count']) ?? 0;
    }
    final perWeek = rows.isEmpty ? 0 : (total / rows.length).round();
    if (perWeek <= 0) {
      _assume('これから来る受注: 週ごとの到着の実績が無いため足していない', missing: true);
      return;
    }
    final horizon = (_num(_snap['horizon_days']) ?? 365).toInt();
    final weeks = horizon ~/ 7;
    final day0 = DateTime.utc(_now.year, _now.month, _now.day);
    for (var w = 0; w < weeks; w++) {
      final arrive = day0.add(Duration(days: 7 * w));
      for (var k = 0; k < perWeek; k++) {
        final id = 'forecast-${w + 1}-${k + 1}';
        jobs.add(_Job(
          id: id,
          label: '将来の受注 ${w + 1}週-${k + 1}',
          itemId: tpl.itemId,
          quantity: tpl.quantity,
          dueAt: arrive.add(_hours(tpl.dueOffsetDays * 24)),
          isForecast: true,
        ));
      }
    }
    _assume('これから来る受注: 実績の平均 週 $perWeek 件を、入力の型で $weeks 週ぶん足した');
  }

  int _compareJobs(_Job a, _Job b) {
    if (a.express != b.express) return a.express ? -1 : 1;
    final ad = a.dueAt, bd = b.dueAt;
    if (ad != null || bd != null) {
      if (ad == null) return 1;
      if (bd == null) return -1;
      final c = ad.compareTo(bd);
      if (c != 0) return c;
    }
    return a.id.compareTo(b.id);
  }

  // ───────────── 需要を満たす ─────────────

  _Supply _need(String item, double qty, int depth, Set<String> stack) {
    const eps = 1e-9;
    if (qty <= eps) return _Supply(_now, const [], false);
    var remaining = qty;
    var best = _Supply(_now, const [], false);

    final stock = _stock[item] ?? 0;
    if (stock > 0) {
      final take = stock < remaining ? stock : remaining;
      _stock[item] = stock - take;
      remaining -= take;
      best = _Supply(_now, [
        PathStep(kind: 'stock', itemId: item, start: _now, end: _now),
      ], false);
    }
    final inbound = _inbound[item];
    if (remaining > eps && inbound != null) {
      for (final x in inbound) {
        if (remaining <= eps) break;
        if (x.qty <= eps) continue;
        final take = x.qty < remaining ? x.qty : remaining;
        x.qty -= take;
        remaining -= take;
        final due = x.due.isBefore(_now) ? _now : x.due;
        if (due.isAfter(best.end)) {
          best = _Supply(due, [
            PathStep(kind: 'inbound', itemId: item, start: _now, end: due),
          ], false);
        }
      }
    }
    if (remaining <= eps) return best;

    final route = _routes[item];
    final made = (route != null && route.isNotEmpty)
        ? _make(item, remaining, route, depth, stack)
        : _buy(item);
    return made.end.isAfter(best.end) ? made : best;
  }

  _Supply _buy(String item) {
    final sup = _suppliers[item];
    if (sup == null || sup.isEmpty) {
      _assume('品目 $item は、工程も仕入先も DB に無い。入手に時間がかからないものとして計算した',
          missing: true);
      return _Supply(_now, const [], false);
    }
    final s = sup.first;
    var hours = s.leadHours;
    final late = _supplierLate[s.id];
    if (late != null) {
      switch (settings.supplierDelay) {
        case SupplierDelayMode.none:
          break;
        case SupplierDelayMode.expected:
          hours += late.rate * late.days * 24;
        case SupplierDelayMode.mean:
          hours += late.days * 24;
      }
    }
    final end = _now.add(_hours(hours));
    return _Supply(end, [
      PathStep(kind: 'purchase', itemId: item, start: _now, end: end),
    ], false);
  }

  _Supply _make(
      String item, double qty, List<_Step> route, int depth, Set<String> stack) {
    if (depth > 30 || stack.contains(item)) {
      _assume('品目 $item の部品表が循環している(または深すぎる)。以降は展開しない');
      return _Supply(_now, const [], false);
    }
    stack.add(item);
    var ready = _Supply(_now, const [], false);
    for (final b in _bom[item] ?? const <_Bom>[]) {
      final child = _need(b.childId, qty * b.quantity, depth + 1, stack);
      if (child.end.isAfter(ready.end)) ready = child;
    }
    stack.remove(item);

    var at = ready.end;
    final path = [...ready.path];
    var unfinished = ready.unfinished;
    final transfer = settings.transferHours ?? 0;
    for (final step in route) {
      final r = _runStep(item, step, at);
      path.add(r.step);
      unfinished = unfinished || r.beyond;
      at = r.step.end.add(_hours(transfer));
    }
    return _Supply(at, path, unfinished);
  }

  ({PathStep step, bool beyond}) _runStep(String item, _Step step, DateTime ready) {
    final key = '$item|${step.taskId}';
    var hours = step.hours;
    if (settings.useCalibration) hours *= _ratio[key] ?? 1;
    if (settings.useDefectRate) {
      final d = _defect[key];
      if (d != null) hours /= (1 - (d > 0.9 ? 0.9 : d));
    }
    final setup = settings.setupHours ?? 0;
    final eqs = [for (final e in step.equipmentIds) if (_cal.containsKey(e)) e];

    if (eqs.isEmpty || step.fullyOutsourced) {
      if (step.outsourceable || step.fullyOutsourced) {
        final end = ready.add(_hours(step.outsourceHours ?? hours));
        return (
          step: PathStep(
              kind: 'outsource',
              itemId: item,
              taskId: step.taskId,
              start: ready,
              end: end),
          beyond: false,
        );
      }
      _assume('工程 ${step.taskId} は使える設備が DB に無い。能力に制限なしで、標準時間だけかかるものとして計算した',
          missing: true);
      final end = ready.add(_hours(hours));
      return (
        step: PathStep(
            kind: 'operation',
            itemId: item,
            taskId: step.taskId,
            start: ready,
            end: end),
        beyond: false,
      );
    }

    int? workerIdx;
    if (_workerFree.isNotEmpty) {
      workerIdx = 0;
      for (var i = 1; i < _workerFree.length; i++) {
        if (_workerFree[i].isBefore(_workerFree[workerIdx!])) workerIdx = i;
      }
    }

    _Slot? best;
    String? bestEq;
    for (final e in eqs) {
      var start = ready;
      if (_eqFree[e]!.isAfter(start)) start = _eqFree[e]!;
      if (workerIdx != null && _workerFree[workerIdx].isAfter(start)) {
        start = _workerFree[workerIdx];
      }
      final slot = _cal[e]!.advance(start, (hours + setup) * (_failureFactor[e] ?? 1));
      if (best == null || slot.end.isBefore(best.end)) {
        best = slot;
        bestEq = e;
      }
    }
    final slot = best!;
    final eq = bestEq!;
    _eqFree[eq] = slot.end;
    if (workerIdx != null) _workerFree[workerIdx] = slot.end;
    for (final s in slot.segments) {
      _segments.add(LoadSegment(eq, s.$1, s.$2));
    }
    if (slot.beyond) _beyond = true;
    return (
      step: PathStep(
          kind: 'operation',
          itemId: item,
          taskId: step.taskId,
          equipmentId: eq,
          start: slot.segments.isEmpty ? ready : slot.segments.first.$1,
          end: slot.end),
      beyond: slot.beyond,
    );
  }

  // ───────────── 前提 ─────────────

  void _assume(String text, {bool missing = false}) {
    _assumptions.putIfAbsent(text, () => Assumption(text, missingInput: missing));
  }

  void _addSettingAssumptions() {
    final t = settings.transferHours;
    _assume(
        t == null
            ? '工程間・出荷までの移動時間: 未入力のため 0 時間で計算した'
            : '工程間・出荷までの移動時間: $t 時間(全体で 1 つ)',
        missing: t == null);
    final w = settings.workers;
    _assume(w == null ? '作業者: 人数に制限なし(設備だけが能力)' : '作業者: 同時に $w 人まで(作業の間は 1 人が付く)');
    final s = settings.setupHours;
    _assume(s == null ? '段取り替え: 未入力のため 0 時間で計算した' : '段取り替え: 1 回 $s 時間',
        missing: s == null);
    if (settings.equipmentFailure) {
      final r = settings.repairHours;
      _assume(
          (r == null || r <= 0)
              ? '設備の故障: 修理時間(repairHours)が未入力のため見込んでいない'
              : '設備の故障: 異常の率 × 修理 $r 時間を、稼働時間の減りとして見込んだ(期待値)',
          missing: r == null || r <= 0);
    } else {
      _assume('設備の故障: 考えない');
    }
    _assume(switch (settings.supplierDelay) {
      SupplierDelayMode.none => '仕入先の遅れ: 考えない',
      SupplierDelayMode.expected => '仕入先の遅れ: 遅れた割合 × 平均の遅れ日数を足した(期待値)',
      SupplierDelayMode.mean => '仕入先の遅れ: 遅れたときの平均の遅れ日数を足した(保守的)',
    });
    _assume(settings.useDefectRate ? '不良・手直し: 不良率から作業時間を 1 ÷ (1 − 不良率) 倍にした' : '不良・手直し: 考えない');
    _assume(settings.useCalibration ? '作業時間: 標準時間 × 実績の比(実績の無い工程は 1)' : '作業時間: 標準時間のまま');
    final o = settings.overtimeHoursPerDay;
    _assume(o == null || o <= 0 ? '残業: 考えない' : '残業: 稼働日ごとに $o 時間を追加');
    if (!settings.useFutureOrders) _assume('これから来る受注: 考えない(今ある受注と候補だけ)');
    _assume('設備: 1 度に 1 ロット。先に処理した受注が資源を取り、後の受注は空きに入り込まない');
    _assume('着手済みの計画の進捗は、受注の残と在庫で反映する(仕掛品は使わない)');
  }

  // ───────────── 読み取り ─────────────

  List<Map> _list(String key) => _listOf(_snap[key]);

  static List<Map> _listOf(Object? v) =>
      v is List ? [for (final e in v) if (e is Map) e] : <Map>[];
}

class _Job {
  _Job({
    required this.id,
    required this.label,
    required this.itemId,
    required this.quantity,
    this.dueAt,
    this.express = false,
    this.isCandidate = false,
    this.isForecast = false,
  });
  final String id;
  final String label;
  final String itemId;
  final double quantity;
  final DateTime? dueAt;
  final bool express;
  final bool isCandidate;
  final bool isForecast;
}

class _Supply {
  _Supply(this.end, this.path, this.unfinished);
  final DateTime end;
  final List<PathStep> path;
  final bool unfinished;
}

class _Step {
  _Step({
    required this.sequence,
    required this.taskId,
    required this.hours,
    required this.equipmentIds,
    required this.outsourceable,
    required this.fullyOutsourced,
    this.outsourceHours,
  });
  final int sequence;
  final String taskId;
  final double hours;
  final List<String> equipmentIds;
  final bool outsourceable;
  final bool fullyOutsourced;
  final double? outsourceHours;
}

class _Bom {
  _Bom(this.childId, this.quantity);
  final String childId;
  final double quantity;
}

class _Supplier {
  _Supplier({required this.id, required this.priority, required this.leadHours});
  final String id;
  final int priority;
  final double leadHours;
}

class _Inbound {
  _Inbound(this.id, this.qty, this.due);
  final String id;
  double qty;
  final DateTime due;
}

class _Slot {
  _Slot(this.end, this.segments, this.beyond);
  final DateTime end;
  final List<(DateTime, DateTime)> segments;
  final bool beyond;
}

/// 設備の稼働の窓(日ごとの始業〜終業)。
class _Calendar {
  final List<(DateTime, DateTime)> windows = [];
  double totalHours = 0;
  int dayCount = 0;

  void add(DateTime start, DateTime end, double baseHours) {
    windows.add((start, end));
    totalHours += baseHours;
    dayCount++;
  }

  void sort() => windows.sort((a, b) => a.$1.compareTo(b.$1));

  _Slot advance(DateTime from, double hours) {
    var lo = 0, hi = windows.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (windows[mid].$2.isAfter(from)) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    var idx = lo;
    var remaining = (hours * 3600).round(); // 秒
    var cur = from;
    final segs = <(DateTime, DateTime)>[];
    while (remaining > 0) {
      if (idx >= windows.length) {
        return _Slot(cur.add(Duration(seconds: remaining)), segs, true);
      }
      final w = windows[idx];
      final s = cur.isAfter(w.$1) ? cur : w.$1;
      final avail = w.$2.difference(s).inSeconds;
      if (avail <= 0) {
        idx++;
        continue;
      }
      final use = avail < remaining ? avail : remaining;
      final e = s.add(Duration(seconds: use));
      segs.add((s, e));
      remaining -= use;
      cur = e;
      if (use >= avail) idx++;
    }
    return _Slot(cur, segs, false);
  }
}

Duration _hours(double h) => Duration(seconds: (h * 3600).round());

double? _num(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

String? _str(Object? v) => v is String ? v : null;

final _wallRe = RegExp(r'(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?)?');

/// 時刻の文字を、時差を無視した壁時計の時刻(UTC の入れ物)にする。
DateTime? _wall(String s) {
  final m = _wallRe.firstMatch(s);
  if (m == null) return null;
  return DateTime.utc(
    int.parse(m[1]!),
    int.parse(m[2]!),
    int.parse(m[3]!),
    int.parse(m[4] ?? '0'),
    int.parse(m[5] ?? '0'),
    int.parse(m[6] ?? '0'),
  );
}

DateTime? _date(Object? v) => v is String ? _wall(v) : null;

Duration _time(Object? v) {
  if (v is! String) return const Duration(hours: 8);
  final p = v.split(':');
  if (p.length < 2) return const Duration(hours: 8);
  return Duration(
    hours: int.tryParse(p[0]) ?? 8,
    minutes: int.tryParse(p[1]) ?? 0,
    seconds: p.length > 2 ? (double.tryParse(p[2])?.floor() ?? 0) : 0,
  );
}
