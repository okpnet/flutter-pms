import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:quality/quality_api.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  WorkEfficiencyGraphRow work(
    double qty,
    double good,
    double sec,
    double prod,
  ) => WorkEfficiencyGraphRow(
    period: period.from,
    workQuantity: qty,
    goodQuantity: good,
    workSeconds: sec,
    productiveSeconds: prod,
  );

  test('良品率: 良品数量の合計 ÷ 作業数量の合計', () {
    final c =
        goodRateContent(period, [
              work(100, 90, 0, 0),
              work(100, 100, 0, 0),
            ], GraphLocale.ja)
            as BoxLineContent;
    expect(c.data.line.values.first, closeTo(95, 1e-9));
  });

  test('稼働率: 手直しを除いた時間の割合', () {
    final c =
        operatingRateContent(period, [
              work(0, 0, 1000, 800),
              work(0, 0, 1000, 1000),
            ], GraphLocale.ja)
            as BoxLineContent;
    expect(c.data.line.values.first, closeTo(90, 1e-9));
  });

  test('異常区分の異常率: 棒は異常の数量、折れ線は分子 ÷ 分母', () {
    ComplaintSeriesGraphRow r(bool den, double q) => ComplaintSeriesGraphRow(
      date: period.from,
      isDenominator: den,
      quantity: q,
    );
    final c =
        complaintSeriesContent(
              period,
              [r(true, 1), r(true, 1), r(true, 1), r(true, 1), r(false, 1)],
              GraphLocale.ja,
              kindLabel: '受注',
            )
            as BarLineContent;
    expect(c.data.stacks.single.values.first, 1);
    expect(c.data.line.values.first, closeTo(25, 1e-9));
  });

  test('異常区分の異常率: 分母が無い区切りは 0', () {
    final c =
        complaintSeriesContent(period, [], GraphLocale.ja, kindLabel: 'x')
            as BarLineContent;
    expect(c.data.line.values.every((v) => v == 0), isTrue);
  });

  test('元は 2 + 5 件でキーが重ならない', () {
    final keys = [
      for (final s in rateGraphSources(
        GraphQLClient(
          link: HttpLink('http://localhost/graphql'),
          cache: GraphQLCache(),
        ),
        GraphLocale.ja,
      ))
        s.key,
    ];
    expect(keys.length, 7);
    expect(keys.toSet().length, 7);
  });
}
