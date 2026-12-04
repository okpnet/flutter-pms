import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';

Widget _host(Widget child, {double width = 600, ThemeData? theme}) =>
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    );

final _radar = RadarData(
  axes: ['溶接', '旋盤', '検査', '設計'],
  series: [
    GraphSeries(label: '田中', values: [4, 3, 5, 2]),
    GraphSeries(label: '目標', values: [3, 3, 3, 3]),
  ],
);

final _barLine = BarLineData(
  categories: ['1', '2', '3', '4'],
  stacks: const [
    GraphSeries(label: '国内', values: [10, 20, 15, 30]),
    GraphSeries(label: '海外', values: [5, 5, 10, 10]),
  ],
  line: const GraphSeries(label: '目標', values: [12, 22, 28, 38]),
  sharedAxis: true,
);

final _boxLine = BoxLineData(
  categories: const ['1', '2', '3'],
  boxes: const [
    BoxStat(min: 90, q1: 93, median: 95, q3: 97, max: 99),
    BoxStat(min: 85, q1: 90, median: 93, q3: 96, max: 98),
    BoxStat(min: 92, q1: 94, median: 96, q3: 97, max: 100),
  ],
  line: const GraphSeries(label: '平均', values: [94.5, 92, 95.5]),
);

void main() {
  group('データ', () {
    test('バー+ライン: 棒の合計を計算する。折れ線は累計にせず、与えた値のまま', () {
      expect(_barLine.totals, [15, 25, 25, 40]);
      expect(_barLine.line.values, [12, 22, 28, 38]);
    });

    test('箱ひげ: 値の並びから四分位を作る(線形補間)', () {
      final b = BoxStat.fromValues([5, 1, 3, 2, 4]);
      expect([b.min, b.q1, b.median, b.q3, b.max], [1, 2, 3, 4, 5]);
    });

    test('JSON にできる', () {
      expect(_radar.toJson()['axes'], ['溶接', '旋盤', '検査', '設計']);
      expect((_barLine.toJson()['line'] as Map)['label'], '目標');
      expect(_barLine.toJson()['sharedAxis'], true);
      expect(_boxLine.toJson()['line'], isA<Map>());
    });
  });

  group('範囲', () {
    test('標準は 1 か月。月の日数だけ区切る', () {
      final p = GraphPeriod.defaultPeriod(DateTime(2026, 2, 15));
      expect(p.unit, GraphRangeUnit.month);
      expect(p.from, DateTime(2026, 2));
      expect(p.to, DateTime(2026, 3));
      expect(p.bucketCount, 28);
      expect(p.bucketLabels.first, '1');
      expect(p.bucketLabels.last, '28');
    });

    test('時・日・年の区切り', () {
      final end = DateTime(2026, 12, 3, 14, 20);
      final hour = GraphPeriod(GraphRangeUnit.hour, end);
      expect(hour.from, DateTime(2026, 12, 3, 14));
      expect(hour.bucketCount, 12);
      expect(hour.bucketStart(1), DateTime(2026, 12, 3, 14, 5));
      final day = GraphPeriod(GraphRangeUnit.day, end);
      expect(day.to, DateTime(2026, 12, 4));
      expect(day.bucketCount, 24);
      final year = GraphPeriod(GraphRangeUnit.year, end);
      expect(year.from, DateTime(2026));
      expect(year.to, DateTime(2027));
      expect(year.bucketCount, 12);
    });
  });

  group('軸', () {
    test('きりのよい目盛り', () {
      final s = AxisScale.nice([0, 87]);
      expect(s.min, 0);
      expect(s.max, greaterThanOrEqualTo(87));
      expect(s.interval, 20);
    });

    test('0 から始めない(率)', () {
      final s = AxisScale.nice([85, 100], zeroBased: false);
      expect(s.min, lessThanOrEqualTo(85));
      expect(s.max, greaterThanOrEqualTo(100));
    });

    test('数値を短くする', () {
      expect(compactNumber(1200), '1.2K');
      expect(compactNumber(3400000), '3.4M');
      expect(compactNumber(50), '50');
    });
  });

  group('テーマ', () {
    testWidgets('登録が無ければ ColorScheme から作る', (tester) async {
      late GraphTheme graph;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (c) {
              graph = GraphTheme.of(c);
              return const SizedBox();
            },
          ),
        ),
      );
      final scheme = ThemeData().colorScheme;
      expect(graph.palette.first, scheme.primary);
      expect(graph.palette.length, greaterThanOrEqualTo(6));
      expect(graph.seriesColor(graph.palette.length), graph.palette.first);
    });

    testWidgets('ThemeData.extensions で差し替えられる(棒の太さ・色)', (tester) async {
      late GraphTheme graph;
      const custom = GraphTheme(
        palette: [Colors.red, Colors.blue],
        axisColor: Colors.black,
        gridColor: Colors.grey,
        labelColor: Colors.black54,
        titleStyle: TextStyle(),
        labelStyle: TextStyle(),
        barWidth: 30,
      );
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (c) {
              graph = GraphTheme.of(c);
              return const SizedBox();
            },
          ),
          theme: ThemeData(extensions: const [custom]),
        ),
      );
      expect(graph.barWidth, 30);
      expect(graph.palette.first, Colors.red);
    });
  });

  group('範囲の区切り', () {
    test('時刻を区切りの番号に振り分け、範囲の外は null', () {
      final month = GraphPeriod(GraphRangeUnit.month, DateTime(2026, 12, 15));
      expect(month.bucketIndexOf(DateTime(2026, 12, 1)), 0);
      expect(month.bucketIndexOf(DateTime(2026, 12, 31, 23, 59)), 30);
      expect(month.bucketIndexOf(DateTime(2027, 1, 1)), isNull);
      expect(month.bucketIndexOf(DateTime(2026, 11, 30)), isNull);
      final year = GraphPeriod(GraphRangeUnit.year, DateTime(2026, 6, 1));
      expect(year.bucketIndexOf(DateTime(2026, 3, 10)), 2);
      final day = GraphPeriod(GraphRangeUnit.day, DateTime(2026, 12, 4, 10));
      expect(day.bucketIndexOf(DateTime(2026, 12, 4, 13, 5)), 13);
      final hour = GraphPeriod(
        GraphRangeUnit.hour,
        DateTime(2026, 12, 4, 10, 30),
      );
      expect(hour.bucketIndexOf(DateTime(2026, 12, 4, 10, 17)), 3);
      expect(hour.bucketIndexOf(DateTime(2026, 12, 4, 11)), isNull);
    });
  });

  group('グラフ', () {
    testWidgets('枠の高さは幅の 1/3(バー・ライン)、表題は上部の中央', (tester) async {
      await tester.pumpWidget(
        _host(BarLineGraph(title: '力量', data: _barLine), width: 600),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('graphFrame'))),
        const Size(600, 200),
      );
      final title = tester.getCenter(find.byKey(const ValueKey('graphTitle')));
      final frame = tester.getRect(find.byKey(const ValueKey('graphFrame')));
      expect(title.dx, closeTo(frame.center.dx, 1));
      expect(title.dy, lessThan(frame.top + 30));
      await tester.pumpWidget(
        _host(BarLineGraph(title: '力量', data: _barLine), width: 300),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('graphFrame'))),
        const Size(300, 100),
      );
    });

    testWidgets(
      'レーダー: 複数のデータを並べ、サブタイトルが 1 つずつ出る。1 行の数は columns まで(多いときは折り返して全部出す)',
      (tester) async {
        RadarData p(String s) =>
            RadarData(subtitle: s, axes: _radar.axes, series: _radar.series);
        final panels = [p('A'), p('B'), p('C'), p('D'), p('E')];
        await tester.pumpWidget(
          _host(
            RadarGraph(
              title: '力量',
              panels: panels,
              columns: RadarGraph.columnsForHalf,
            ),
            width: 600,
          ),
        );
        expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(5));
        await tester.pumpWidget(
          _host(
            RadarGraph(
              title: '力量',
              panels: panels,
              columns: RadarGraph.columnsForFull,
            ),
            width: 900,
          ),
        );
        expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(5));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('レーダー: 凡例を左・右に選べる', (tester) async {
      for (final pos in [GraphLegendPosition.left, GraphLegendPosition.right]) {
        await tester.pumpWidget(
          _host(
            RadarGraph(title: '力量', panels: [_radar], legendPosition: pos),
            width: 600,
          ),
        );
        final legend = tester.getCenter(find.text('田中')).dx;
        final center = tester
            .getCenter(find.byKey(const ValueKey('graphFrame')))
            .dx;
        expect(
          pos == GraphLegendPosition.left ? legend < center : legend > center,
          isTrue,
        );
      }
    });

    testWidgets('どんな幅でも例外が出ない。狭いときは「表示できません」(最小幅・高さ不足)', (tester) async {
      final panels = [
        for (final s in ['A', 'B', 'C', 'D'])
          RadarData(subtitle: s, axes: _radar.axes, series: _radar.series),
      ];
      final graphs = <Widget>[
        RadarGraph(
          title: '力量',
          panels: panels,
          columns: 4,
          unavailableText: '表示できません',
        ),
        BarLineGraph(
          title: '売上',
          data: _barLine,
          valueAxisName: '円',
          lineAxisName: '件',
          categoryAxisName: '日',
          unavailableText: '表示できません',
        ),
        BoxLineGraph(
          title: '良品率',
          data: _boxLine,
          boxLabel: '偏差',
          valueAxisName: '%',
          categoryAxisName: '日',
          unavailableText: '表示できません',
        ),
      ];
      for (final g in graphs) {
        for (final w in [1, 20, 80, 150, 199, 200, 260, 320, 420, 600, 1400]) {
          await tester.pumpWidget(_host(g, width: w.toDouble()));
          expect(
            tester.takeException(),
            isNull,
            reason: '${g.runtimeType} width=$w',
          );
        }
      }
      await tester.pumpWidget(_host(graphs.first, width: 100));
      expect(find.byKey(const ValueKey('graphUnavailable')), findsOneWidget);
      expect(find.text('表示できません'), findsOneWidget);
      await tester.pumpWidget(_host(graphs.first, width: 900));
      expect(find.byKey(const ValueKey('graphUnavailable')), findsNothing);
    });

    testWidgets('レーダー: 幅が足りないときは、折り返して全部出す(高さは 1 行分ずつ増える)', (tester) async {
      final panels = [
        for (final s in ['A', 'B', 'C', 'D'])
          RadarData(subtitle: s, axes: _radar.axes, series: _radar.series),
      ];
      Finder frame() => find.byKey(const ValueKey('graphFrame'));
      await tester.pumpWidget(
        _host(RadarGraph(title: '力量', panels: panels, columns: 4), width: 900),
      );
      expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(4));
      expect(
        tester.getSize(frame()).height,
        closeTo(tester.getSize(frame()).width / 3, 0.01),
      );
      await tester.pumpWidget(
        _host(RadarGraph(title: '力量', panels: panels, columns: 4), width: 480),
      );
      expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(4));
      // 2 × 2: 高さは幅の 1/3 より高く、同じ行に 2 つ並ぶ
      expect(
        tester.getSize(frame()).height,
        greaterThan(tester.getSize(frame()).width / 3 + 30),
      );
      final ys = {
        for (final s in ['A', 'B', 'C', 'D'])
          tester.getCenter(find.text(s)).dy.round(),
      };
      expect(ys.length, 2);
    });

    testWidgets('レーダー: 4 つ横 1 列(1/1)は枠が幅の 1/3 のまま。狭いときは高くなる', (tester) async {
      final panels = [
        for (final s in ['A', 'B', 'C', 'D'])
          RadarData(subtitle: s, axes: _radar.axes, series: _radar.series),
      ];
      Finder frame() => find.byKey(const ValueKey('graphFrame'));
      await tester.pumpWidget(
        _host(RadarGraph(title: '力量', panels: panels, columns: 4), width: 1000),
      );
      var s = tester.getSize(frame());
      expect(s.height, closeTo(s.width / 3, 0.01));
      final ys = {
        for (final t in ['A', 'B', 'C', 'D'])
          tester.getCenter(find.text(t)).dy.round(),
      };
      expect(ys.length, 1);
      // 幅 1/2 の設定(columns 2)は、1 行 2 つで、4 つなら 2 × 2 に折り返す(全部出す)
      await tester.pumpWidget(
        _host(RadarGraph(title: '力量', panels: panels, columns: 2), width: 600),
      );
      expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(4));
      final rows = {
        for (final t in ['A', 'B', 'C', 'D'])
          tester.getCenter(find.text(t)).dy.round(),
      };
      expect(rows.length, 2);
      s = tester.getSize(frame());
      expect(s.height, greaterThan(s.width / 3 + 20));
      // 狭い(500 未満)ときは凡例が上になり、レーダーの高さが確保される
      await tester.pumpWidget(
        _host(RadarGraph(title: '力量', panels: panels, columns: 2), width: 420),
      );
      s = tester.getSize(frame());
      expect(s.height, greaterThan(s.width / 3 + 20));
      expect(tester.takeException(), isNull);
    });

    testWidgets('軸名とマークの大きさを受け取れる', (tester) async {
      await tester.pumpWidget(
        _host(
          BarLineGraph(
            title: '売上',
            data: _barLine,
            markRadius: 5,
            valueAxisName: '円',
            lineAxisName: '件',
            categoryAxisName: '日',
          ),
        ),
      );
      expect(find.byKey(const ValueKey('graphLeftAxisName')), findsOneWidget);
      expect(find.text('日'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('標準: 棒の角はシャープ・マークは 2', () {
      final t = GraphTheme.fromScheme(
        const ColorScheme.light(),
        const TextTheme(),
      );
      expect(t.barRadius, 0);
      expect(t.pointRadius, 2);
    });

    testWidgets('レーダー: 表題と凡例が出る', (tester) async {
      await tester.pumpWidget(_host(RadarGraph(title: '力量', panels: [_radar])));
      expect(find.text('力量'), findsOneWidget);
      expect(find.text('田中'), findsOneWidget);
      expect(find.text('目標'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('バー+ライン: 描画でき、区分と折れ線の凡例が出る', (tester) async {
      await tester.pumpWidget(_host(BarLineGraph(title: '売上', data: _barLine)));
      expect(find.text('売上'), findsOneWidget);
      expect(find.text('国内'), findsOneWidget);
      expect(find.text('海外'), findsOneWidget);
      expect(find.text('目標'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('バー+ライン: 棒が大きく折れ線が小さくても描画が終わる(右の軸は折れ線の範囲で目盛る)', (tester) async {
      final big = BarLineData(
        categories: [for (var i = 0; i < 31; i++) '${i + 1}'],
        stacks: [
          GraphSeries(
            label: '売上',
            values: [for (var i = 0; i < 31; i++) 800000.0 + i * 1000],
          ),
        ],
        line: GraphSeries(
          label: '件数',
          values: [for (var i = 0; i < 31; i++) 3.0 + i % 5],
        ),
      );
      await tester.pumpWidget(_host(BarLineGraph(title: '売上', data: big)));
      expect(find.text('件数'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('バー+ライン: 別の軸(右)でも描画できる', (tester) async {
      final separate = BarLineData(
        categories: _barLine.categories,
        stacks: _barLine.stacks,
        line: const GraphSeries(label: '件数', values: [3, 5, 4, 8]),
      );
      await tester.pumpWidget(_host(BarLineGraph(title: '売上', data: separate)));
      expect(find.text('件数'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('箱ひげ+ライン: 描画でき、平均の凡例が出る', (tester) async {
      await tester.pumpWidget(
        _host(BoxLineGraph(title: '良品率', data: _boxLine, boxLabel: '偏差')),
      );
      expect(find.text('良品率'), findsOneWidget);
      expect(find.text('偏差'), findsOneWidget);
      expect(find.text('平均'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ダークテーマでも描画できる', (tester) async {
      await tester.pumpWidget(
        _host(
          BarLineGraph(title: '売上', data: _barLine),
          theme: ThemeData.dark(),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
