import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:plan_change/plan_change_api.dart';

void main() {
  final period = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4));

  test('計画変更: 種類ごとの件数と未反映の件数', () {
    PlanChangeGraphRow row({
      bool c = false,
      bool ch = false,
      bool s = false,
      bool u = false,
    }) => PlanChangeGraphRow(
      changeAt: period.from,
      isCancel: c,
      isChange: ch,
      isStop: s,
      isUnreflected: u,
    );
    final content =
        planChangeContent(period, [
              row(c: true, u: true),
              row(c: true),
              row(ch: true),
              row(s: true, u: true),
            ], GraphLocale.ja)
            as BarLineContent;
    expect(content.data.stacks[0].values.first, 2);
    expect(content.data.stacks[1].values.first, 1);
    expect(content.data.stacks[2].values.first, 1);
    expect(content.data.line.values.first, 2);
  });

  test('範囲の外の変更は数えない', () {
    final content =
        planChangeContent(period, [
              PlanChangeGraphRow(
                changeAt: period.to,
                isCancel: true,
                isChange: false,
                isStop: false,
                isUnreflected: false,
              ),
            ], GraphLocale.ja)
            as BarLineContent;
    expect(content.data.stacks[0].values.every((v) => v == 0), isTrue);
  });
}
