import 'dart:io';
import 'dart:math' as math;

import 'package:dashboard_container/dashboard_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:logger_provider/logger_provider.dart';
import 'package:settings_keeper/settings_keeper.dart';
import 'package:theme_lib/theme_lib.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final logger = await DefaultLoggerProvider.fromConfig(
    const LoggerProviderConfig(),
  );
  // 配置は、一時フォルダのファイルへ保存する(再起動しても残る)
  final directory = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}dashboard_container_example',
  );
  runApp(ExampleApp(logger: logger, storage: FileSettingsStorage(directory)));
}

/// 見本の件数の元。区分と利害関係者(顧客・外部)のフィルタグループを持つ。
class DemoCountSource implements ICountSource {
  DemoCountSource(this.key, this.label, this.counts);

  @override
  final String key;

  @override
  final String label;

  /// フィルタの項目のキー(null は条件なし)→ 件数。
  final Map<String?, int> counts;

  @override
  List<CountFilterGroup> get groups => const [
    CountFilterGroup(
      key: 'kind',
      label: '区分',
      options: [
        CountFilterOption(key: 'product', label: '製品'),
        CountFilterOption(key: 'part', label: '部品'),
      ],
    ),
    CountFilterGroup(
      key: 'stakeholder',
      label: '利害関係者',
      options: [
        CountFilterOption(key: 'customer', label: '顧客'),
        CountFilterOption(key: 'supplier', label: '外部'),
      ],
    ),
  ];

  @override
  Future<int> count(CountFilterOption? option) async =>
      counts[option?.key] ?? counts[null] ?? 0;
}

final demoSources = <ICountSource>[
  DemoCountSource('shipping', '当日出荷', {
    null: 12,
    'product': 7,
    'part': 5,
    'customer': 9,
    'supplier': 3,
  }),
  DemoCountSource('delay', '進捗遅延', {
    null: 4,
    'product': 3,
    'part': 1,
    'customer': 2,
    'supplier': 2,
  }),
  DemoCountSource('order', '受注', {null: 40, 'product': 25, 'part': 15}),
];

/// 初期の配置(Full・1/2・1/4)。
List<CountContainerSpec> defaultLayout() => [
  const CountContainerSpec(
    id: 'full',
    size: CountContainerSize.full,
    tiles: [
      CountTileSpec(id: 'f1', sourceKey: 'shipping', groupKey: 'kind'),
      CountTileSpec(id: 'f2', sourceKey: 'delay', groupKey: 'stakeholder'),
      CountTileSpec(id: 'f3', sourceKey: 'order', groupKey: 'kind'),
    ],
  ),
  const CountContainerSpec(
    id: 'half',
    size: CountContainerSize.half,
    tiles: [
      CountTileSpec(id: 'h1', sourceKey: 'shipping', groupKey: 'stakeholder'),
      CountTileSpec(id: 'h2', sourceKey: 'delay', groupKey: 'kind'),
    ],
  ),
  const CountContainerSpec(
    id: 'quarter',
    size: CountContainerSize.quarter,
    tiles: [CountTileSpec(id: 'q1', sourceKey: 'order', groupKey: 'kind')],
  ),
];

/// 件数のコンテナ を単体で確認するアプリ。ダッシュボードの領域だけを表示する。
class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key, required this.logger, required this.storage});

  final ILoggerProvider logger;
  final SettingsStorage storage;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      loggerProvider.overrideWithValue(logger),
      themeLoggerProvider.overrideWithValue(logger),
      settingsStorageProvider.overrideWithValue(storage),
      countSourcesProvider.overrideWithValue(demoSources),
      graphSourcesProvider.overrideWithValue(demoGraphSources),
    ],
    child: Consumer(
      builder: (context, ref, _) => MaterialApp(
        title: '件数のコンテナ (example)',
        theme: ref.watch(lightThemeProvider),
        darkTheme: ref.watch(darkThemeProvider),
        themeMode: ref.watch(themeModeProvider),
        home: const _Home(),
      ),
    ),
  );
}

class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  @override
  void initState() {
    super.initState();
    // 初回(保存が無い)だけ、初期の配置にする
    Future<void>.microtask(() async {
      final notifier = ref.read(dashboardContainersProvider.notifier);
      if (!await notifier.restore()) await notifier.replace(defaultLayout());
      final graphs = ref.read(dashboardGraphsProvider.notifier);
      if (!await graphs.restore()) await graphs.replace(defaultGraphs());
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('件数のコンテナ (example)'),
      actions: [
        TextButton(
          onPressed: () {
            ref
                .read(dashboardContainersProvider.notifier)
                .replace(defaultLayout());
            ref.read(dashboardGraphsProvider.notifier).replace(defaultGraphs());
          },
          child: const Text('初期の配置に戻す'),
        ),
      ],
    ),
    body: const Padding(
      padding: EdgeInsets.all(16),
      child: SingleChildScrollView(child: DashboardContainerArea()),
    ),
  );
}

/// 見本のグラフの元。範囲(時・日・月・年)から、区切りごとの見本のデータを作る。
/// 実際の元は、DB の view・照会から取得する(機能・アプリが提供する)。
class DemoGraphSource implements IGraphSource {
  const DemoGraphSource(this.key, this.label, this.kind);

  @override
  final String key;

  @override
  final String label;

  @override
  final GraphKind kind;

  @override
  Future<GraphContent> load(GraphPeriod period) async {
    final n = period.bucketCount;
    final labels = period.bucketLabels;
    double wave(int i, double base, double amp) => base + amp * math.sin(i / 3);
    switch (kind) {
      case GraphKind.radar:
        const axes = ['溶接', '旋盤', 'フライス', '検査', '設計', '段取り'];
        const target = GraphSeries(label: '目標', values: [3, 3, 3, 3, 3, 3]);
        return const RadarContent(
          panels: [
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
          ],
        );
      case GraphKind.barLine:
        return BarLineContent(
          data: BarLineData(
            categories: labels,
            stacks: [
              GraphSeries(
                label: '国内',
                values: [for (var i = 0; i < n; i++) wave(i, 800000, 300000)],
              ),
              GraphSeries(
                label: '海外',
                values: [for (var i = 0; i < n; i++) wave(i, 300000, 150000)],
              ),
            ],
            line: GraphSeries(
              label: '件数',
              values: [
                for (var i = 0; i < n; i++) wave(i, 20, 8).roundToDouble(),
              ],
            ),
          ),
          valueAxisName: '金額(円)',
          lineAxisName: '件数',
        );
      case GraphKind.boxLine:
        return BoxLineContent(
          data: BoxLineData(
            categories: labels,
            boxes: [
              for (var i = 0; i < n; i++)
                BoxStat.fromValues([
                  for (var k = 0; k < 9; k++) wave(i, 93, 3) + k * 0.25,
                ]),
            ],
            line: GraphSeries(
              label: '平均',
              values: [for (var i = 0; i < n; i++) wave(i, 94, 2)],
            ),
          ),
          boxLabel: '偏差(四分位・最小〜最大)',
          valueAxisName: '良品率(%)',
          valueFormat: (v) => v.toStringAsFixed(0),
        );
    }
  }
}

const demoGraphSources = <IGraphSource>[
  DemoGraphSource('skill', '力量', GraphKind.radar),
  DemoGraphSource('sales', '売上', GraphKind.barLine),
  DemoGraphSource('rate', '良品率', GraphKind.boxLine),
];

/// 初期のグラフの配置(1/1 のレーダー、1/2 のバー+ラインと箱ひげ+ライン)。
List<GraphContainerSpec> defaultGraphs() => const [
  GraphContainerSpec(
    id: 'skill',
    sourceKey: 'skill',
    size: GraphContainerSize.full,
  ),
  GraphContainerSpec(id: 'sales', sourceKey: 'sales'),
  GraphContainerSpec(id: 'rate', sourceKey: 'rate'),
];
