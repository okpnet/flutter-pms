import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:settings_keeper/settings_keeper.dart';
import 'package:theme_lib/theme_lib.dart';

/// 範囲に応じた見本のデータを返す元。読み込んだ範囲を記録する。
class _Source implements IGraphSource {
  _Source(this.key, this.label, this.kind, this.loaded);

  @override
  final String key;
  @override
  final String label;
  @override
  final GraphKind kind;
  final List<GraphPeriod> loaded;

  @override
  Future<GraphContent> load(GraphPeriod period) async {
    loaded.add(period);
    final n = period.bucketCount;
    final labels = period.bucketLabels;
    List<double> v(double base) => [for (var i = 0; i < n; i++) base + i];
    switch (kind) {
      case GraphKind.radar:
        const axes = ['溶接', '旋盤', '検査'];
        return RadarContent(
          panels: [
            for (final s in ['田中', '佐藤', '鈴木', '高橋'])
              RadarData(
                subtitle: s,
                axes: axes,
                series: const [
                  GraphSeries(label: '現在', values: [3, 4, 2]),
                ],
              ),
          ],
        );
      case GraphKind.barLine:
        return BarLineContent(
          data: BarLineData(
            categories: labels,
            stacks: [GraphSeries(label: '国内', values: v(100))],
            line: GraphSeries(label: '件数', values: v(10)),
          ),
          valueAxisName: '金額',
        );
      case GraphKind.boxLine:
        return BoxLineContent(
          data: BoxLineData(
            categories: labels,
            boxes: [
              for (var i = 0; i < n; i++)
                BoxStat.fromValues([90, 92, 94, 96, 98]),
            ],
            line: GraphSeries(label: '平均', values: v(94)),
          ),
          boxLabel: '偏差',
        );
    }
  }
}

ProviderContainer _container(
  SettingsStorage storage,
  List<IGraphSource> sources,
) {
  final container = ProviderContainer(
    overrides: [
      loggerProvider.overrideWithValue(const NoopLoggerProvider()),
      themeLoggerProvider.overrideWithValue(const NoopLoggerProvider()),
      settingsStorageProvider.overrideWithValue(storage),
      graphSourcesProvider.overrideWithValue(sources),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Widget _app(ProviderContainer container, Widget body) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: body,
          ),
        ),
      ),
    );

void main() {
  late List<GraphPeriod> loaded;
  late List<IGraphSource> sources;
  setUp(() {
    loaded = [];
    sources = [
      _Source('skill', '力量', GraphKind.radar, loaded),
      _Source('sales', '売上', GraphKind.barLine, loaded),
      _Source('rate', '良品率', GraphKind.boxLine, loaded),
    ];
  });

  group('保存', () {
    test('JSON の往復。読めない値は捨て、単位・大きさが不明なら標準(月・1/2)', () {
      const spec = GraphContainerSpec(
        id: 'g1',
        sourceKey: 'sales',
        size: GraphContainerSize.full,
        unit: GraphRangeUnit.year,
      );
      final back = GraphContainerSpec.tryFromJson(spec.toJson())!;
      expect(back.id, 'g1');
      expect(back.size, GraphContainerSize.full);
      expect(back.unit, GraphRangeUnit.year);
      expect(GraphContainerSpec.tryFromJson({'id': 1}), isNull);
      final d = GraphContainerSpec.tryFromJson({
        'id': 'x',
        'sourceKey': 's',
        'size': '??',
        'unit': '??',
      })!;
      expect(d.size, GraphContainerSize.half);
      expect(d.unit, GraphRangeUnit.month);
    });

    test('件数のコンテナとは別のキー(ユーザーごと)で保存・復元する', () async {
      final storage = InMemorySettingsStorage();
      final a = _container(storage, sources);
      await a
          .read(dashboardGraphsProvider.notifier)
          .addGraph(const GraphContainerSpec(id: 'g1', sourceKey: 'sales'));
      await a
          .read(dashboardGraphsProvider.notifier)
          .update(
            'g1',
            unit: GraphRangeUnit.day,
            size: GraphContainerSize.full,
          );
      final b = _container(storage, sources);
      expect(await b.read(dashboardGraphsProvider.notifier).restore(), isTrue);
      final g = b.read(dashboardGraphsProvider).single;
      expect(g.unit, GraphRangeUnit.day);
      expect(g.size, GraphContainerSize.full);
      expect(b.read(dashboardContainersProvider), isEmpty);
      expect(
        DashboardGraphOriginator.key,
        isNot(DashboardContainerOriginator.key),
      );
    });

    test('並び替え・削除', () async {
      final c = _container(InMemorySettingsStorage(), sources);
      final n = c.read(dashboardGraphsProvider.notifier);
      await n.addGraph(const GraphContainerSpec(id: 'a', sourceKey: 'skill'));
      await n.addGraph(const GraphContainerSpec(id: 'b', sourceKey: 'rate'));
      await n.moveGraph('b', -1);
      expect(
        [for (final g in c.read(dashboardGraphsProvider)) g.id],
        ['b', 'a'],
      );
      await n.moveGraph('b', -1); // 範囲外は動かさない
      expect(c.read(dashboardGraphsProvider).first.id, 'b');
      await n.removeGraph('b');
      expect(c.read(dashboardGraphsProvider).single.id, 'a');
    });
  });

  group('表示', () {
    testWidgets('3 種類のグラフが出る。範囲(標準は月)を選ぶと、その範囲で読み直して保存する', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _container(InMemorySettingsStorage(), sources);
      await c.read(dashboardGraphsProvider.notifier).replace(const [
        GraphContainerSpec(
          id: 'g1',
          sourceKey: 'skill',
          size: GraphContainerSize.full,
        ),
        GraphContainerSpec(id: 'g2', sourceKey: 'sales'),
        GraphContainerSpec(id: 'g3', sourceKey: 'rate'),
      ]);
      await tester.pumpWidget(_app(c, const DashboardContainerArea()));
      await tester.pumpAndSettle();
      expect(find.byType(RadarGraph), findsOneWidget);
      expect(find.byType(BarLineGraph), findsOneWidget);
      expect(find.byType(BoxLineGraph), findsOneWidget);
      expect(find.text('範囲: 月'), findsNWidgets(3));
      expect(loaded.every((p) => p.unit == GraphRangeUnit.month), isTrue);
      // 幅: 1/1 は全幅、1/2 は半分
      final full = tester
          .getSize(find.byKey(const ValueKey('graphContainer:g1')))
          .width;
      final half = tester
          .getSize(find.byKey(const ValueKey('graphContainer:g2')))
          .width;
      expect(half, closeTo((full - 12) / 2, 0.5));
      // レーダー: 幅 1/1 は 1 行 4 つ
      expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(4));

      loaded.clear();
      await tester.tap(find.byKey(const ValueKey('graphRange:g2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('年').last);
      await tester.pumpAndSettle();
      expect(
        c.read(dashboardGraphsProvider).firstWhere((g) => g.id == 'g2').unit,
        GraphRangeUnit.year,
      );
      expect(loaded.single.unit, GraphRangeUnit.year);
      expect(tester.takeException(), isNull);
    });

    testWidgets('幅 1/2 のレーダーは 1 行 2 つ(4 つなら 2 × 2)。元が無いときは「未設定」', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _container(InMemorySettingsStorage(), sources);
      await c.read(dashboardGraphsProvider.notifier).replace(const [
        GraphContainerSpec(id: 'g1', sourceKey: 'skill'),
        GraphContainerSpec(id: 'g2', sourceKey: 'none'),
      ]);
      await tester.pumpWidget(_app(c, const DashboardContainerArea()));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('radarSubtitle')), findsNWidgets(4));
      final ys = {
        for (final s in ['田中', '佐藤', '鈴木', '高橋'])
          tester.getCenter(find.text(s)).dy.round(),
      };
      expect(ys.length, 2);
      expect(find.text('未設定のグラフです'), findsOneWidget);
    });

    testWidgets('狭い画面では、1/2 も横幅いっぱい', (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _container(InMemorySettingsStorage(), sources);
      await c.read(dashboardGraphsProvider.notifier).replace(const [
        GraphContainerSpec(id: 'g2', sourceKey: 'sales'),
      ]);
      await tester.pumpWidget(_app(c, const DashboardContainerArea()));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const ValueKey('graphContainer:g2'))).width,
        closeTo(500 - 32, 0.5),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('編集', () {
    testWidgets('追加・元/大きさ/範囲の変更・並び替え・削除ができ、保存される', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _container(InMemorySettingsStorage(), sources);
      await tester.pumpWidget(
        _app(
          c,
          const GraphContainerEditorSection(
            newId: DashboardContainerEditor.newId,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('グラフがありません。追加してください。'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('addGraph')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('addGraph')));
      await tester.pumpAndSettle();
      final list = c.read(dashboardGraphsProvider);
      expect(list, hasLength(2));
      expect(list.first.sourceKey, 'skill'); // 先頭の元
      expect(list.first.unit, GraphRangeUnit.month); // 標準は月
      final id = list.first.id;

      await tester.tap(find.byKey(ValueKey('graphSize:$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1/1').last);
      await tester.pumpAndSettle();
      expect(
        c.read(dashboardGraphsProvider).first.size,
        GraphContainerSize.full,
      );

      await tester.tap(find.byKey(ValueKey('graphUnit:$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('日').last);
      await tester.pumpAndSettle();
      expect(c.read(dashboardGraphsProvider).first.unit, GraphRangeUnit.day);

      await tester.tap(find.byKey(ValueKey('graphDown:$id')));
      await tester.pumpAndSettle();
      expect(c.read(dashboardGraphsProvider).last.id, id);
      await tester.tap(find.byKey(ValueKey('graphDelete:$id')));
      await tester.pumpAndSettle();
      expect(c.read(dashboardGraphsProvider), hasLength(1));
    });

    testWidgets('元が無いときは追加できない', (tester) async {
      final c = _container(InMemorySettingsStorage(), const []);
      await tester.pumpWidget(
        _app(
          c,
          const GraphContainerEditorSection(
            newId: DashboardContainerEditor.newId,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('addGraph')),
      );
      expect(button.onPressed, isNull);
    });
  });
}
