import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:sales/sales_api.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  test('売上: 出荷済み・未出荷の積み上げと受注明細数', () {
    final content =
        salesAmountContent(period, [
              SalesAmountGraphRow(
                date: period.from,
                orderAmount: 100,
                shippedAmount: 30,
                orderDetailCount: 2,
              ),
              SalesAmountGraphRow(
                date: period.from,
                orderAmount: 50,
                shippedAmount: 80,
                orderDetailCount: 1,
              ),
            ], GraphLocale.ja)
            as BarLineContent;
    expect(content.data.stacks[0].values.first, 110);
    // 150 - 110 = 40(出荷が受注を超えた行があっても負にならない合計での差)
    expect(content.data.stacks[1].values.first, 40);
    expect(content.data.line.values.first, 3);
  });

  test('出荷納期遵守率: 全体の率', () {
    final content =
        shippingComplianceContent(period, [
              ShippingComplianceGraphRow(date: period.from, onTime: 3, late: 1),
            ], const GraphLocale('en'))
            as BoxLineContent;
    expect(content.data.line.values.first, 75);
    expect(content.data.line.label, 'Overall rate');
  });
}
