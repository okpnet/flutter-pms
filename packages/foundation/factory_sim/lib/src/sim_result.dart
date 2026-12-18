/// 時系列の粒度。
enum Granularity { hour, day, week, month, year }

/// 完了までの道筋の 1 区間(最も遅くなる原因の連なり)。
class PathStep {
  const PathStep({
    required this.kind,
    required this.itemId,
    required this.start,
    required this.end,
    this.taskId,
    this.equipmentId,
  });

  /// `stock`(在庫)・`inbound`(入荷予定)・`purchase`(購入)・
  /// `operation`(自社の工程)・`outsource`(外注)。
  final String kind;
  final String itemId;
  final String? taskId;
  final String? equipmentId;
  final DateTime start;
  final DateTime end;

  Map<String, Object?> toJson() => {
        'kind': kind,
        'item_id': itemId,
        'task_id': taskId,
        'equipment_id': equipmentId,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
      };
}

/// 受注 1 件(または候補・将来の受注)の結果。
class JobResult {
  const JobResult({
    required this.id,
    required this.label,
    required this.itemId,
    required this.quantity,
    required this.completionAt,
    required this.express,
    required this.isCandidate,
    required this.isForecast,
    required this.unfinished,
    required this.criticalPath,
    this.dueAt,
  });

  final String id;
  final String label;
  final String itemId;
  final double quantity;
  final DateTime? dueAt;
  final DateTime completionAt;
  final bool express;
  final bool isCandidate;
  final bool isForecast;

  /// 期間(カレンダーの末日)までに終わらない。
  final bool unfinished;
  final List<PathStep> criticalPath;

  /// 納期 − 完了(日)。納期が無いとき null。正は余裕、負は遅れ。
  double? get slackDays => dueAt == null
      ? null
      : dueAt!.difference(completionAt).inMinutes / (60 * 24);

  bool get isLate => unfinished || (slackDays != null && slackDays! < 0);

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        'item_id': itemId,
        'quantity': quantity,
        'due_at': dueAt?.toIso8601String(),
        'completion_at': completionAt.toIso8601String(),
        'slack_days': slackDays,
        'late': isLate,
        'express': express,
        'candidate': isCandidate,
        'forecast': isForecast,
        'unfinished': unfinished,
        'critical_path': [for (final s in criticalPath) s.toJson()],
      };
}

/// 設備の稼働の 1 区間(カレンダーの窓の中)。
class LoadSegment {
  const LoadSegment(this.equipmentId, this.start, this.end);
  final String equipmentId;
  final DateTime start;
  final DateTime end;
}

/// 設備の負荷の 1 区切り。
class LoadBucket {
  const LoadBucket({
    required this.start,
    required this.busyHours,
    required this.capacityHours,
  });
  final DateTime start;
  final double busyHours;
  final double capacityHours;

  double get utilization => capacityHours <= 0 ? 0 : busyHours / capacityHours;
}

/// 前提の 1 件(使った値と、入力が足りないかどうか)。
class Assumption {
  const Assumption(this.text, {this.missingInput = false});
  final String text;

  /// 設定の入力が足りない(既定で計算した)。
  final bool missingInput;

  Map<String, Object?> toJson() => {'text': text, 'missing_input': missingInput};
}

/// シミュレーションの結果。同じ入力なら必ず同じ。
class SimulationResult {
  SimulationResult({
    required this.startedAt,
    required this.jobs,
    required this.assumptions,
    required this.segments,
    required this.windows,
  });

  /// 計算の起点(スナップショットの作成時刻)。
  final DateTime startedAt;
  final List<JobResult> jobs;
  final List<Assumption> assumptions;
  final List<LoadSegment> segments;

  /// 設備ごとの稼働の窓(始業〜終業)。
  final Map<String, List<(DateTime, DateTime)>> windows;

  List<JobResult> get candidates =>
      [for (final j in jobs) if (j.isCandidate) j];

  /// 設備(省略時は全設備の合計)の負荷を、粒度ごとに集計する。
  List<LoadBucket> loadSeries(Granularity g, {String? equipmentId}) {
    final busy = <DateTime, double>{};
    final cap = <DateTime, double>{};
    void spread(DateTime s, DateTime e, Map<DateTime, double> into) {
      var cur = s;
      while (cur.isBefore(e)) {
        final next = _nextBoundary(cur, g);
        final to = next.isBefore(e) ? next : e;
        final key = _floor(cur, g);
        into[key] = (into[key] ?? 0) + to.difference(cur).inSeconds / 3600;
        cur = to;
      }
    }

    for (final s in segments) {
      if (equipmentId != null && s.equipmentId != equipmentId) continue;
      spread(s.start, s.end, busy);
    }
    for (final entry in windows.entries) {
      if (equipmentId != null && entry.key != equipmentId) continue;
      for (final w in entry.value) {
        spread(w.$1, w.$2, cap);
      }
    }
    final keys = {...busy.keys, ...cap.keys}.toList()..sort();
    return [
      for (final k in keys)
        LoadBucket(
            start: k, busyHours: busy[k] ?? 0, capacityHours: cap[k] ?? 0),
    ];
  }

  Map<String, Object?> toJson() => {
        'started_at': startedAt.toIso8601String(),
        'jobs': [for (final j in jobs) j.toJson()],
        'assumptions': [for (final a in assumptions) a.toJson()],
      };
}

DateTime _floor(DateTime t, Granularity g) => switch (g) {
      Granularity.hour => DateTime.utc(t.year, t.month, t.day, t.hour),
      Granularity.day => DateTime.utc(t.year, t.month, t.day),
      Granularity.week =>
        DateTime.utc(t.year, t.month, t.day - (t.weekday - 1)),
      Granularity.month => DateTime.utc(t.year, t.month),
      Granularity.year => DateTime.utc(t.year),
    };

DateTime _nextBoundary(DateTime t, Granularity g) {
  final f = _floor(t, g);
  return switch (g) {
    Granularity.hour => f.add(const Duration(hours: 1)),
    Granularity.day => DateTime.utc(f.year, f.month, f.day + 1),
    Granularity.week => DateTime.utc(f.year, f.month, f.day + 7),
    Granularity.month => DateTime.utc(f.year, f.month + 1),
    Granularity.year => DateTime.utc(f.year + 1),
  };
}
