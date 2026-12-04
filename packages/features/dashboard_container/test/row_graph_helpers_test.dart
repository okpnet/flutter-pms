import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));
  DateTime? d(DateTime? x) => x;

  test('sumByBucket: 範囲外は数えず、同じ区切りは足す', () {
    final inRange = period.from;
    final sums = sumByBucket<DateTime?>(
      period,
      [
        inRange,
        inRange,
        period.to, // 終端は範囲外
        null,
      ],
      d,
      (_) => 2,
    );
    expect(sums.length, period.bucketCount);
    expect(sums.first, 4);
    expect(sums.fold<double>(0, (a, b) => a + b), 4);
  });

  test('ratioBoxLine: 折れ線は区切りごとの全体の率、行の無い区切りは全体の率で補う', () {
    final content = ratioBoxLine<(DateTime, double, double)>(
      period: period,
      rows: [(period.from, 1, 2), (period.from, 3, 4)],
      dateOf: (r) => r.$1,
      numeratorOf: (r) => r.$2,
      denominatorOf: (r) => r.$3,
      lineLabel: 'rate',
    );
    final line = content.data.line.values;
    expect(line.first, closeTo(4 / 6 * 100, 1e-9));
    // 全体の率 = 4/6
    expect(line.last, closeTo(4 / 6 * 100, 1e-9));
    expect(content.data.boxes.length, period.bucketCount);
    expect(content.data.boxes.first.max, closeTo(75, 1e-9));
    expect(content.data.boxes.first.min, closeTo(50, 1e-9));
  });

  test('ratioBoxLine: 行が無いときは 0', () {
    final content = ratioBoxLine<int>(
      period: period,
      rows: const [],
      dateOf: (_) => null,
      numeratorOf: (_) => 0,
      denominatorOf: (_) => 0,
      lineLabel: 'rate',
    );
    expect(content.data.line.values.every((v) => v == 0), isTrue);
  });
}
