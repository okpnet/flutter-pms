import 'dart:math' as math;

/// 軸の目盛り(0 から始まる最大値と間隔)。
class AxisScale {
  const AxisScale({
    required this.min,
    required this.max,
    required this.interval,
  });

  final double min;
  final double max;
  final double interval;

  /// [values] の最小・最大を含む、きりのよい目盛り。目盛りは約 [ticks] 個。
  factory AxisScale.nice(
    Iterable<double> values, {
    int ticks = 4,
    bool zeroBased = true,
  }) {
    var lo = zeroBased ? 0.0 : values.fold<double>(double.infinity, math.min);
    var hi = values.fold<double>(
      zeroBased ? 0.0 : double.negativeInfinity,
      math.max,
    );
    if (!lo.isFinite) lo = 0;
    if (!hi.isFinite) hi = 1;
    if (hi <= lo) hi = lo + 1;
    final rough = (hi - lo) / ticks;
    final magnitude = math
        .pow(10, (math.log(rough) / math.ln10).floor())
        .toDouble();
    final residual = rough / magnitude;
    final step =
        (residual <= 1.5
            ? 1
            : residual <= 3
            ? 2
            : residual <= 7
            ? 5
            : 10) *
        magnitude;
    return AxisScale(
      min: (lo / step).floor() * step,
      max: (hi / step).ceil() * step,
      interval: step,
    );
  }
}

/// 軸の数値を短くする(1,200 → 1.2K、3,400,000 → 3.4M)。通貨・単位は呼び出し側が付ける。
String compactNumber(double v) {
  final a = v.abs();
  String trim(double x) =>
      x.toStringAsFixed(x >= 100 || x == x.roundToDouble() ? 0 : 1);
  if (a >= 1e9) return '${trim(v / 1e9)}B';
  if (a >= 1e6) return '${trim(v / 1e6)}M';
  if (a >= 1e3) return '${trim(v / 1e3)}K';
  return trim(v);
}
