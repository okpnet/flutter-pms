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
  const RadarData({required this.axes, required this.series, this.subtitle});

  /// サブタイトル(1 つのレーダーチャートに 1 つ。例: 担当者の名前)。null・空は出さない。
  final String? subtitle;

  /// 軸の名前(例: 力量の名称)。
  final List<String> axes;

  /// 系列(例: 担当者・目標)。各 `values` の長さは [axes] と同じ。
  final List<GraphSeries> series;

  Map<String, Object?> toJson() => {
    if (subtitle != null) 'subtitle': subtitle,
    'axes': axes,
    'series': [for (final s in series) s.toJson()],
  };
}

/// バー+ラインのデータ(金額など)。
///
/// 棒は分類(横軸の区切り)ごとの値を、区分([stacks])で積み上げる。折れ線([line])は、**その区切り(時点)の値**
/// (累計ではない。マーク付き)。折れ線が棒と同じ単位(目標・前年など)なら [sharedAxis] を true にして軸を 1 本にし、
/// 別の単位(件数・率など)なら false(既定)で、右に別の目盛りを出す。
@immutable
class BarLineData {
  const BarLineData({
    required this.categories,
    required this.stacks,
    required this.line,
    this.sharedAxis = false,
  });

  /// 分類(横軸)の名前。
  final List<String> categories;

  /// 棒の区分。各 `values` の長さは [categories] と同じ。
  final List<GraphSeries> stacks;

  /// 折れ線(その区切りの値)。`values` の長さは [categories] と同じ。
  final GraphSeries line;

  /// 折れ線が棒と同じ単位か(true = 左の軸を共有する。false = 右に別の軸)。
  final bool sharedAxis;

  /// 分類ごとの合計(棒の高さ)。
  List<double> get totals => [
    for (var i = 0; i < categories.length; i++)
      stacks.fold<double>(0, (sum, s) => sum + s.values[i]),
  ];

  Map<String, Object?> toJson() => {
    'categories': categories,
    'stacks': [for (final s in stacks) s.toJson()],
    'line': line.toJson(),
    'sharedAxis': sharedAxis,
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
