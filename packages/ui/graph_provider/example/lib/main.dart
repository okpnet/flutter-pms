import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  runApp(ExampleApp(logger: logger));
}

/// グラフの確認用アプリ。範囲(時・日・月・年。標準は月)・幅(1/1・1/2)・表示モードを切り替えて、
/// 見た目(太さ・色・凡例・高さ = 幅の 1/3)を確かめる。データは範囲から作る見本。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger});

  final ILoggerProvider logger;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [themeLoggerProvider.overrideWithValue(logger)],
      child: const _Themed(),
    );
  }
}

class _Themed extends ConsumerStatefulWidget {
  const _Themed();

  @override
  ConsumerState<_Themed> createState() => _ThemedState();
}

class _ThemedState extends ConsumerState<_Themed> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'graph_provider example',
      theme: ref.watch(lightThemeProvider),
      darkTheme: ref.watch(darkThemeProvider),
      themeMode: _mode,
      home: GraphGallery(mode: _mode, onMode: (m) => setState(() => _mode = m)),
    );
  }
}

/// 幅の選択(ダッシュボードのウィジェットの幅。全幅の 1/1・1/2)。
enum GraphWidth { full, half }

/// これより狭い幅(タブレット・スマートフォン)では、1/2 を 1/1 にする。
const _tabletMaxWidth = 840.0;

class GraphGallery extends StatefulWidget {
  const GraphGallery({
    super.key,
    required this.mode,
    required this.onMode,
    this.now,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onMode;

  /// 範囲の基準の日時(テスト用。無いときは現在)。
  final DateTime? now;

  @override
  State<GraphGallery> createState() => _GraphGalleryState();
}

class _GraphGalleryState extends State<GraphGallery> {
  GraphRangeUnit _unit = GraphRangeUnit.month; // 標準は 1 か月
  GraphWidth _width = GraphWidth.half;
  GraphLegendPosition _legend = GraphLegendPosition.right;
  double? _mark;

  static const _unitLabel = {
    GraphRangeUnit.hour: '時',
    GraphRangeUnit.day: '日',
    GraphRangeUnit.month: '月',
    GraphRangeUnit.year: '年',
  };

  @override
  Widget build(BuildContext context) {
    final period = GraphPeriod(_unit, widget.now ?? DateTime.now());
    final labels = period.bucketLabels;
    final n = labels.length;
    return Scaffold(
      appBar: AppBar(title: const Text('graph_provider')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<GraphRangeUnit>(
                  key: const Key('range'),
                  segments: [
                    for (final u in GraphRangeUnit.values)
                      ButtonSegment(value: u, label: Text(_unitLabel[u]!)),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (s) => setState(() => _unit = s.first),
                ),
                SegmentedButton<GraphWidth>(
                  key: const Key('width'),
                  segments: const [
                    ButtonSegment(value: GraphWidth.full, label: Text('1/1')),
                    ButtonSegment(value: GraphWidth.half, label: Text('1/2')),
                  ],
                  selected: {_width},
                  onSelectionChanged: (s) => setState(() => _width = s.first),
                ),
                SegmentedButton<GraphLegendPosition>(
                  key: const Key('radarLegend'),
                  segments: const [
                    ButtonSegment(
                      value: GraphLegendPosition.left,
                      label: Text('凡例 左'),
                    ),
                    ButtonSegment(
                      value: GraphLegendPosition.right,
                      label: Text('凡例 右'),
                    ),
                  ],
                  selected: {_legend},
                  onSelectionChanged: (s) => setState(() => _legend = s.first),
                ),
                SegmentedButton<double?>(
                  key: const Key('mark'),
                  segments: const [
                    ButtonSegment(value: null, label: Text('マーク 標準')),
                    ButtonSegment(value: 4.0, label: Text('マーク 大')),
                  ],
                  selected: {_mark},
                  onSelectionChanged: (s) => setState(() => _mark = s.first),
                ),
                SegmentedButton<ThemeMode>(
                  key: const Key('mode'),
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('システム')),
                    ButtonSegment(value: ThemeMode.light, label: Text('ライト')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('ダーク')),
                  ],
                  selected: {widget.mode},
                  onSelectionChanged: (s) => widget.onMode(s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 12.0;
                final full = constraints.maxWidth - 24;
                // タブレット・スマートフォンの幅では、1/2 も 1/1 にする(横に並べると狭すぎるため)
                final narrow = constraints.maxWidth < _tabletMaxWidth;
                final effective = narrow ? GraphWidth.full : _width;
                final w = effective == GraphWidth.full
                    ? full
                    : (full - gap) / 2;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final chart in _charts(labels, n, effective))
                        SizedBox(width: w.floorToDouble(), child: chart),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _charts(List<String> labels, int n, GraphWidth width) {
    final rnd = math.Random(7);
    double wave(int i, double base, double amp) =>
        base + amp * math.sin(i / 3) + rnd.nextDouble() * amp * 0.5;
    final amount = BarLineData(
      categories: labels,
      // 折れ線は、その日(時点)の件数(累計ではない。別の単位なので右の軸)
      line: GraphSeries(
        label: '件数',
        values: [for (var i = 0; i < n; i++) wave(i, 20, 8).roundToDouble()],
      ),
      stacks: [
        GraphSeries(
          label: '国内',
          values: [for (var i = 0; i < n; i++) wave(i, 800000, 300000)],
        ),
        GraphSeries(
          label: '海外',
          values: [for (var i = 0; i < n; i++) wave(i, 300000, 150000)],
        ),
        GraphSeries(
          label: '外注',
          values: [for (var i = 0; i < n; i++) wave(i, 150000, 60000)],
        ),
      ],
    );
    final rate = BoxLineData(
      categories: labels,
      line: GraphSeries(
        label: '平均',
        values: [for (var i = 0; i < n; i++) wave(i, 94, 2)],
      ),
      boxes: [
        for (var i = 0; i < n; i++)
          BoxStat.fromValues([
            for (var k = 0; k < 9; k++) wave(i, 93, 4) + k * 0.25,
          ]),
      ],
    );
    // 担当者ごとに 1 つのレーダー(サブタイトル = 担当者)。系列 = 現在・目標
    const axes = ['溶接', '旋盤', 'フライス', '検査', '設計', '段取り'];
    const target = GraphSeries(label: '目標', values: [3, 3, 3, 3, 3, 3]);
    const skills = [
      RadarData(
        subtitle: '田中',
        axes: axes,
        series: [
          GraphSeries(label: '現在', values: [4, 3, 2, 5, 3, 4]),
          target,
        ],
      ),
      RadarData(
        subtitle: '佐藤',
        axes: axes,
        series: [
          GraphSeries(label: '現在', values: [2, 4, 4, 3, 5, 2]),
          target,
        ],
      ),
      RadarData(
        subtitle: '鈴木',
        axes: axes,
        series: [
          GraphSeries(label: '現在', values: [3, 3, 5, 2, 4, 3]),
          target,
        ],
      ),
      RadarData(
        subtitle: '高橋',
        axes: axes,
        series: [
          GraphSeries(label: '現在', values: [5, 2, 3, 4, 2, 5]),
          target,
        ],
      ),
    ];
    return [
      BarLineGraph(
        title: '売上(円)',
        data: amount,
        markRadius: _mark,
        valueAxisName: '金額(円)',
        unavailableText: '表示できません',
        lineAxisName: '件数',
        categoryAxisName: '日',
      ),
      BoxLineGraph(
        title: '良品率(%)',
        data: rate,
        markRadius: _mark,
        valueAxisName: '率(%)',
        unavailableText: '表示できません',
        categoryAxisName: '日',
        boxLabel: '偏差(四分位・最小〜最大)',
        valueFormat: (v) => v.toStringAsFixed(0),
      ),
      RadarGraph(
        title: '力量',
        panels: skills,
        unavailableText: '表示できません',
        columns: width == GraphWidth.full
            ? RadarGraph.columnsForFull
            : RadarGraph.columnsForHalf,
        legendPosition: _legend,
      ),
    ];
  }
}
