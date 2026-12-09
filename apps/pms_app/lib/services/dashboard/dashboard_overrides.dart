import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:organization/organization_api.dart';
import 'package:plan_change/plan_change_api.dart';
import 'package:production_plan/production_plan_api.dart';
import 'package:purchasing/purchasing_api.dart';
import 'package:quality/quality_api.dart';
import 'package:resource/resource_api.dart';
import 'package:sales/sales_api.dart';

import '../../imports.dart';
import '../graphql/graphql_overrides.dart' show graphqlClientProvider;

/// 件数の元(暫定のモック)。当日出荷・進捗遅延・受注の件数と、区分・利害関係者のフィルタグループを持つ。
///
/// GraphQL の `totalCount`(`ShippingTodayPage`・`WorkPlanDelayPage`)を返す取得元ができたら、
/// `RepositoryCountSource`(`IDataRepository<int>`)へ置き換える。
class MockCountSource implements ICountSource {
  const MockCountSource(this.key, this.label, this.counts);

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

const mockCountSources = <ICountSource>[
  MockCountSource('shippingToday', '当日出荷', {
    null: 12,
    'product': 7,
    'part': 5,
    'customer': 9,
    'supplier': 3,
  }),
  MockCountSource('workPlanDelay', '進捗遅延', {
    null: 4,
    'product': 3,
    'part': 1,
    'customer': 2,
    'supplier': 2,
  }),
  MockCountSource('order', '受注', {null: 40, 'product': 25, 'part': 15}),
];

/// 保存された配置が無いときの初期の配置(Full・1/2・1/4)。
List<CountContainerSpec> defaultDashboardLayout() => const [
  CountContainerSpec(
    id: 'full',
    size: CountContainerSize.full,
    tiles: [
      CountTileSpec(id: 'f1', sourceKey: 'shippingToday', groupKey: 'kind'),
      CountTileSpec(
        id: 'f2',
        sourceKey: 'workPlanDelay',
        groupKey: 'stakeholder',
      ),
      CountTileSpec(id: 'f3', sourceKey: 'order', groupKey: 'kind'),
    ],
  ),
  CountContainerSpec(
    id: 'half',
    size: CountContainerSize.half,
    tiles: [
      CountTileSpec(
        id: 'h1',
        sourceKey: 'shippingToday',
        groupKey: 'stakeholder',
      ),
      CountTileSpec(id: 'h2', sourceKey: 'workPlanDelay', groupKey: 'kind'),
    ],
  ),
  CountContainerSpec(
    id: 'quarter',
    size: CountContainerSize.quarter,
    tiles: [CountTileSpec(id: 'q1', sourceKey: 'order', groupKey: 'kind')],
  ),
];

/// ダッシュボードの件数の元(アプリが差し込む)。
List<Override> dashboardOverrides() => [
  countSourcesProvider.overrideWithValue(mockCountSources),
  metricSourcesProvider.overrideWith(_metricSources),
  graphSourcesProvider.overrideWith(_graphSources),
];

/// 集計値の元(従業員数・売り上げ実績・発注金額など)。GraphQL に接続するときだけ。接続しないときは空。
/// 画面(ダッシュボード)に出す部品は、`dashboard_container`が元を選ぶ。
List<IMetricSource> _metricSources(Ref ref) {
  final client = ref.watch(graphqlClientProvider);
  if (client == null) return const [];
  return [
    staffCountMetricSource(client),
    ...salesMetricSources(client),
    ...purchasingMetricSources(client),
    ...resourceMetricSources(client),
    ...productionPlanMetricSources(client),
  ];
}

/// グラフの元(売上・出荷納期遵守率・発注・発注納期遵守率・作業指示の進捗率・担当者の力量・計画変更・異常のパレート図と異常率)。
/// GraphQL に接続するときだけ。接続しないときは空。文字は使用言語(`localeProvider`)に合わせる。
List<IGraphSource> _graphSources(Ref ref) {
  final client = ref.watch(graphqlClientProvider);
  if (client == null) return const [];
  final locale = GraphLocale(ref.watch(localeProvider).languageCode);
  return [
    ...salesGraphSources(client, locale),
    ...purchasingGraphSources(client, locale),
    ...productionPlanGraphSources(client, locale),
    ...organizationGraphSources(client, locale),
    ...planChangeGraphSources(client, locale),
    ...complaintGraphSources(client, locale),
    ...rateGraphSources(client, locale),
  ];
}

/// ログインしたユーザーのダッシュボードの配置を読み出す。
///
/// ユーザーが変わる(ログイン・別のユーザーでの入り直し)たびに、そのユーザーの保存された配置を読む。
/// 保存が無いユーザーは初期の配置にする(保存もする)。ログアウト(ユーザーなし)では何もしない。
/// 配置はユーザーごとに別の識別子で保存される(`DashboardContainerOriginator.keyFor`)。
/// アプリが起動時に1度読む。
final userDashboardProvider = Provider<void>((ref) {
  ref.listen(userSummaryProvider.select((u) => u?.name), (
    previous,
    name,
  ) async {
    if (name == null || name == previous) return;
    final dashboard = ref.read(dashboardContainersProvider.notifier);
    if (!await dashboard.restore()) {
      await dashboard.replace(defaultDashboardLayout());
    }
  });
});
