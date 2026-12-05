import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:quality/quality_api.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  ComplaintKindGraphRow kind(String? name, double cost) =>
      ComplaintKindGraphRow(
        occurentAt: period.from,
        kindName: name,
        cost: cost,
      );

  test('パレート図(件数): 多い順に並び、累積率は 100 で終わる', () {
    final c =
        complaintParetoContent(
              [
                kind('受入', 0),
                kind('作業実績', 0),
                kind('作業実績', 0),
                kind('作業実績', 0),
                kind('設備', 0),
              ],
              GraphLocale.ja,
              byCost: false,
            )
            as BarLineContent;
    expect(c.data.categories, ['作業実績', '受入', '設備']);
    expect(c.data.stacks.single.values, [3, 1, 1]);
    expect(c.data.line.values.last, closeTo(100, 1e-9));
    expect(c.data.line.values.first, closeTo(60, 1e-9));
  });

  test('パレート図(コスト): コストの合計の多い順。コストの無い種類は 0', () {
    final c =
        complaintParetoContent(
              [
                kind('受入', 100),
                kind('作業実績', 250),
                kind('受入', 50),
                kind('設備', 0),
              ],
              GraphLocale.ja,
              byCost: true,
            )
            as BarLineContent;
    expect(c.data.categories, ['作業実績', '受入', '設備']);
    expect(c.data.stacks.single.values, [250, 150, 0]);
  });

  test('パレート図: 行が無くても描ける', () {
    final c =
        complaintParetoContent([], GraphLocale.ja, byCost: false)
            as BarLineContent;
    expect(c.data.categories.length, 1);
    expect(c.data.stacks.single.values, [0]);
  });

  test('種類別の元: 全体の 2 件に加え、発注明細・作業指示の 4 件(キーが重ならない)', () {
    final keys = [
      for (final s in complaintGraphSources(
        GraphQLClient(
          link: HttpLink('http://localhost/graphql'),
          cache: GraphQLCache(),
        ),
        GraphLocale.ja,
      ))
        s.key,
    ];
    expect(keys.length, 8);
    expect(keys.toSet().length, 8);
  });

  test('異常率: 件数の率とコストの率', () {
    final rows = [
      ComplaintRateGraphRow(
        period: period.from,
        amount: 1000,
        hasComplaint: true,
        complaintCost: 100,
      ),
      ComplaintRateGraphRow(
        period: period.from,
        amount: 1000,
        hasComplaint: false,
        complaintCost: 0,
      ),
    ];
    final byCount =
        complaintRateContent(period, rows, GraphLocale.ja, byCost: false)
            as BoxLineContent;
    expect(byCount.data.line.values.first, closeTo(50, 1e-9));
    final byCost =
        complaintRateContent(period, rows, GraphLocale.ja, byCost: true)
            as BoxLineContent;
    expect(byCost.data.line.values.first, closeTo(5, 1e-9));
  });
}
