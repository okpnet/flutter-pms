import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  BaseAmountGraphRow row(double? amount, {bool provisional = false}) =>
      BaseAmountGraphRow(
        date: period.from,
        amountBase: amount,
        provisional: provisional,
      );

  test('基準通貨の金額: 確定と仮のレートを別に積み、換算できない件数を折れ線にする', () {
    final c =
        baseAmountContent(
              period,
              [row(100), row(50), row(30, provisional: true), row(null)],
              GraphLocale.ja,
              confirmedLabel: '出荷金額',
            )
            as BarLineContent;
    expect(c.data.stacks[0].values.first, 150);
    expect(c.data.stacks[1].values.first, 30);
    expect(c.data.line.values.first, 1);
    expect(c.data.stacks[0].label, '出荷金額');
  });

  test('範囲の外の行は数えない', () {
    final c =
        baseAmountContent(
              period,
              [
                BaseAmountGraphRow(
                  date: period.to,
                  amountBase: 999,
                  provisional: false,
                ),
              ],
              GraphLocale.ja,
              confirmedLabel: 'x',
            )
            as BarLineContent;
    expect(c.data.stacks[0].values.every((v) => v == 0), isTrue);
  });
}
