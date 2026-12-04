import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:purchasing/purchasing_api.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  test('発注: 入荷済み・未入荷の積み上げ', () {
    final content =
        purchaseAmountContent(period, [
              PurchaseAmountGraphRow(
                date: period.from,
                purchaseAmount: 100,
                receivedAmount: 40,
              ),
            ], GraphLocale.ja)
            as BarLineContent;
    expect(content.data.stacks[0].values.first, 40);
    expect(content.data.stacks[1].values.first, 60);
    expect(content.data.line.values.first, 100);
  });

  test('発注納期遵守率', () {
    final content =
        purchaseComplianceContent(period, [
              PurchaseComplianceGraphRow(date: period.from, onTime: 1, late: 1),
            ], GraphLocale.ja)
            as BoxLineContent;
    expect(content.data.line.values.first, 50);
  });
}
