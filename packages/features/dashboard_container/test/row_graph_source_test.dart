import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';

void main() {
  test('範囲の絞り込み: 日付の列は yyyy-MM-dd、日時の列は UTC の ISO 8601', () {
    final p = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 15));
    expect(graphRangeFilter('deliveryDate', p, dateOnly: true), {
      'deliveryDate': {
        'greaterThanOrEqualTo': '2026-12-01',
        'lessThan': '2027-01-01',
      },
    });
    final t = graphRangeFilter('changeAt', p)['changeAt'] as Map;
    expect((t['greaterThanOrEqualTo'] as String).endsWith('Z'), isTrue);
  });

  test('日付・数値の読み取り。読めないものは null・0', () {
    expect(parseGraphDate('2026-12-04'), DateTime(2026, 12, 4));
    expect(parseGraphDate('x'), isNull);
    expect(parseGraphDate(null), isNull);
    expect(graphNum('12.5'), 12.5);
    expect(graphNum(null), 0);
    expect(graphNum('abc'), 0);
  });

  test('言語: 日本語以外は英語の文字', () {
    expect(const GraphLocale('ja').pick(ja: 'あ', en: 'a'), 'あ');
    expect(const GraphLocale('en').pick(ja: 'あ', en: 'a'), 'a');
    expect(const GraphLocale('de').pick(ja: 'あ', en: 'a'), 'a');
  });

  test('全ページを、全件数まで読み進めて、範囲の絞り込みを渡す', () async {
    final calls = <(int, int, Map<String, dynamic>)>[];
    final source = RowGraphSource<int>(
      key: 'k',
      label: 'L',
      kind: GraphKind.barLine,
      dateField: 'd',
      dateOnly: true,
      pageSize: 2,
      fetch: ({required first, required offset, required filter}) async {
        calls.add((first, offset, filter));
        final all = [1, 2, 3, 4, 5];
        return GraphRowPage(
          rows: all.skip(offset).take(first).toList(),
          totalCount: all.length,
        );
      },
      build: (period, rows) => BarLineContent(
        data: BarLineData(
          categories: period.bucketLabels,
          stacks: [
            GraphSeries(
              label: 's',
              values: [
                for (var i = 0; i < period.bucketCount; i++)
                  i < rows.length ? rows[i].toDouble() : 0,
              ],
            ),
          ],
          line: GraphSeries(
            label: 'l',
            values: List.filled(period.bucketCount, rows.length.toDouble()),
          ),
        ),
      ),
    );
    final content =
        await source.load(
              GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 4)),
            )
            as BarLineContent;
    expect(calls.map((c) => c.$2), [0, 2, 4]);
    expect(calls.first.$3.keys, ['d']);
    expect(content.data.line.values.first, 5);
  });

  test('空のページで止まる(無限に読まない)', () async {
    var n = 0;
    final source = RowGraphSource<int>(
      key: 'k',
      label: 'L',
      kind: GraphKind.barLine,
      dateField: 'd',
      fetch: ({required first, required offset, required filter}) async {
        n++;
        return const GraphRowPage(rows: [], totalCount: 100);
      },
      build: (p, r) => RadarContent(panels: const []),
    );
    await source.load(GraphPeriod(GraphRangeUnit.day, DateTime(2026, 12, 4)));
    expect(n, 1);
  });
}
