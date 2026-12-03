import 'package:flutter/foundation.dart';

/// 系列(1 本の線・1 つの区分)。[values] は軸・分類の順の値。
@immutable
class GraphSeries {
  const GraphSeries({required this.label, required this.values});

  /// 凡例に出す名前。
  final String label;
  final List<double> values;

  Map<String, Object?> toJson() => {'label': label, 'values': values};
}

/// レーダーチャートのデータ(担当者の力量など)。軸は 3 つ以上(2 つ以下では描けない)。
@immutable
class RadarData {
  const RadarData({required this.axes, required this.series});

  /// 軸の名前(例: 力量の名称)。
  final List<String> axes;

  /// 系列(例: 担当者・目標)。各 `values` の長さは [axes] と同じ。
  final List<GraphSeries> series;

  Map<String, Object?> toJson() => {
    'axes': axes,
    'series': [for (final s in series) s.toJson()],
  };
}

/// 累積バー+ラインのデータ(金額など)。
///
/// 棒は分類(期間の区切り)ごとの値を、区分([stacks])で積み上げる。折れ線は、分類ごとの合計の累計(マーク付き)で、
/// 右の軸に出す。
@immutable
class BarLineData {
  const BarLineData({
    required this.categories,
    required this.stacks,
    required this.cumulativeLabel,
  });

  /// 分類(横軸)の名前。
  final List<String> categories;

  /// 棒の区分。各 `values` の長さは [categories] と同じ。
  final List<GraphSeries> stacks;

  /// 折れ線(累計)の凡例の名前。
  final String cumulativeLabel;

  /// 分類ごとの合計(棒の高さ)。
  List<double> get totals => [
    for (var i = 0; i < categories.length; i++)
      stacks.fold<double>(0, (sum, s) => sum + s.values[i]),
  ];

  /// 合計の累計(折れ線)。
  List<double> get cumulative {
    var run = 0.0;
    return [for (final t in totals) run += t];
  }

  Map<String, Object?> toJson() => {
    'categories': categories,
    'stacks': [for (final s in stacks) s.toJson()],
    'cumulativeLabel': cumulativeLabel,
  };
}

/// 箱ひげ 1 件の統計(偏差)。`min ≤ q1 ≤ median ≤ q3 ≤ max`。
@immutable
class BoxStat {
  const BoxStat({
    required this.min,
    required this.q1,
    required this.median,
    required this.q3,
    required this.max,
  }) : assert(min <= q1 && q1 <= median && median <= q3 && q3 <= max);

  final double min;
  final double q1;
  final double median;
  final double q3;
  final double max;

  /// 値の並びから作る(四分位は線形補間)。空は不可。
  factory BoxStat.fromValues(List<double> values) {
    assert(values.isNotEmpty);
    final v = [...values]..sort();
    double at(double p) {
      final pos = (v.length - 1) * p;
      final lo = pos.floor();
      final hi = pos.ceil();
      return v[lo] + (v[hi] - v[lo]) * (pos - lo);
    }

    return BoxStat(
      min: v.first,
      q1: at(0.25),
      median: at(0.5),
      q3: at(0.75),
      max: v.last,
    );
  }

  Map<String, Object?> toJson() => {
    'min': min,
    'q1': q1,
    'median': median,
    'q3': q3,
    'max': max,
  };
}

/// 箱ひげ+ラインのデータ(率など)。分類ごとの箱ひげ(偏差)と、重ねる折れ線(平均・目標など)。
@immutable
class BoxLineData {
  const BoxLineData({
    required this.categories,
    required this.boxes,
    required this.line,
  });

  /// 分類(横軸)の名前。
  final List<String> categories;

  /// 分類ごとの箱ひげ。長さは [categories] と同じ。
  final List<BoxStat> boxes;

  /// 重ねる折れ線(例: 平均)。`values` の長さは [categories] と同じ。
  final GraphSeries line;

  Map<String, Object?> toJson() => {
    'categories': categories,
    'boxes': [for (final b in boxes) b.toJson()],
    'line': line.toJson(),
  };
}
