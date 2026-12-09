import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:quality_model/quality_model.dart';

/// 異常の種類別の 1 行。パレート図用(DB のビュー `v_complaint_kind_cost`。1 行 = 異常 × 種類)。
class ComplaintKindGraphRow {
  const ComplaintKindGraphRow({
    required this.occurentAt,
    required this.kindName,
    required this.cost,
    this.estimated = false,
  });

  final DateTime? occurentAt;

  /// 種類の名称(パレート図の区分)。
  final String? kindName;

  /// コスト(基準通貨)。数量の無い異常は 0(件数だけ数える)。
  final double cost;

  /// 標準原価での推計か(false は実績の原価・単価)。ビューの boolean の列 `estimated`。
  final bool estimated;
}

/// 異常の率の 1 行(DB のビュー `v_complaint_rate_item`。1 行 = 納期のある品目 1 件)。
class ComplaintRateGraphRow {
  const ComplaintRateGraphRow({
    required this.period,
    required this.amount,
    required this.hasComplaint,
    required this.complaintCost,
  });

  /// 納期(日)。
  final DateTime? period;

  /// 品目の金額(基準通貨。作業指示は標準原価での目安)。
  final double amount;

  /// 異常が 1 件以上ある(boolean の列)。
  final bool hasComplaint;

  /// 異常のコストの合計(基準通貨)。
  final double complaintCost;
}

/// パレート図(バー+ライン)。棒は種類ごとの件数またはコストを大きい順に、折れ線は累積率(%。右の軸)。
///
/// [byCost] が true のときはコストの合計、false のときは件数。範囲の絞り込みは元が行う(区切りは使わない)。
GraphContent complaintParetoContent(
  List<ComplaintKindGraphRow> rows,
  GraphLocale locale, {
  required bool byCost,
}) {
  // 種類ごとの [実績, 推計]。件数のときは実績の側に数える。
  final totals = <String, List<double>>{};
  final unknown = locale.pick(ja: '不明', en: 'Unknown');
  for (final r in rows) {
    final name = (r.kindName == null || r.kindName!.isEmpty)
        ? unknown
        : r.kindName!;
    final t = totals.putIfAbsent(name, () => [0, 0]);
    if (byCost) {
      t[r.estimated ? 1 : 0] += r.cost;
    } else {
      t[0] += 1;
    }
  }
  double sumOf(List<double> t) => t[0] + t[1];
  final entries = totals.entries.toList()
    ..sort((a, b) => sumOf(b.value).compareTo(sumOf(a.value)));
  final sum = entries.fold<double>(0, (a, e) => a + sumOf(e.value));
  var running = 0.0;
  final cumulative = <double>[];
  for (final e in entries) {
    running += sumOf(e.value);
    cumulative.add(sum > 0 ? running / sum * 100 : 0);
  }
  // 空のときも、グラフの部品が描けるように 1 区分だけ持つ。
  final categories = entries.isEmpty
      ? [unknown]
      : [for (final e in entries) e.key];
  List<double> column(int i) =>
      entries.isEmpty ? [0.0] : [for (final e in entries) e.value[i]];
  final hasEstimated = byCost && entries.any((e) => e.value[1] > 0);
  return BarLineContent(
    data: BarLineData(
      categories: categories,
      stacks: [
        GraphSeries(
          label: byCost
              ? locale.pick(ja: '異常のコスト(実績)', en: 'Anomaly cost (actual)')
              : locale.pick(ja: '異常の件数', en: 'Anomaly count'),
          values: column(0),
        ),
        // 推計(ロットの異常は標準原価)があるときだけ、別の区分で積む。
        if (hasEstimated)
          GraphSeries(
            label: locale.pick(
              ja: '異常のコスト(推計)',
              en: 'Anomaly cost (estimated)',
            ),
            values: column(1),
          ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: '累積率(%)', en: 'Cumulative (%)'),
        values: entries.isEmpty ? [0.0] : cumulative,
      ),
    ),
    valueAxisName: byCost
        ? locale.pick(ja: 'コスト', en: 'Cost')
        : locale.pick(ja: '件数', en: 'Count'),
    lineAxisName: locale.pick(ja: '累積率(%)', en: 'Cumulative (%)'),
  );
}

/// 異常率の折れ線(納期の区切りごと)。[byCost] が false のときは「異常のあった品目 ÷ 品目件数」、
/// true のときは「異常のコストの合計 ÷ 品目の金額の合計」。箱は、品目 1 件ごとの率の分布。
GraphContent complaintRateContent(
  GraphPeriod period,
  List<ComplaintRateGraphRow> rows,
  GraphLocale locale, {
  required bool byCost,
}) {
  return ratioBoxLine<ComplaintRateGraphRow>(
    period: period,
    rows: rows,
    dateOf: (r) => r.period,
    numeratorOf: byCost
        ? (r) => r.complaintCost
        : (r) => r.hasComplaint ? 1 : 0,
    denominatorOf: byCost ? (r) => r.amount : (_) => 1,
    lineLabel: byCost
        ? locale.pick(ja: '異常コスト率(全体)', en: 'Anomaly cost rate (overall)')
        : locale.pick(
            ja: '異常のあった品目の率(全体)',
            en: 'Items with anomalies (overall)',
          ),
    boxLabel: locale.pick(ja: '品目ごとの率', en: 'Rate per item'),
    valueAxisName: locale.pick(ja: '率(%)', en: 'Rate (%)'),
  );
}

GraphRowFetch<ComplaintKindGraphRow> _fetchKinds(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$ComplaintKindCostPageRead(
      Options$Query$ComplaintKindCostPageRead(
        variables: Variables$Query$ComplaintKindCostPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVComplaintKindCosts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$ComplaintKindCostPageRead$allVComplaintKindCosts$nodes
                >())
          ComplaintKindGraphRow(
            occurentAt: n.occurentAt,
            kindName: n.kindName,
            cost: graphNum(n.costBase),
            estimated: n.estimated ?? false,
          ),
      ],
    );
  };
}

/// [isPurchase] が null でないときは、発注明細(true。受入の異常)または作業指示(false。作業実績の異常)だけに絞る。
GraphRowFetch<ComplaintRateGraphRow> _fetchRates(
  GraphQLClient client, {
  bool? isPurchase,
}) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$ComplaintRateItemPageRead(
      Options$Query$ComplaintRateItemPageRead(
        variables: Variables$Query$ComplaintRateItemPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVComplaintRateItems;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$ComplaintRateItemPageRead$allVComplaintRateItems$nodes
                >())
          ComplaintRateGraphRow(
            period: parseGraphDate(n.period),
            amount: graphNum(n.amountBase),
            hasComplaint: n.hasComplaint ?? false,
            complaintCost: graphNum(n.complaintCostBase),
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、異常のグラフの元(パレート図 2 件・異常率 2 件)。
List<IGraphSource> complaintGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [
  RowGraphSource<ComplaintKindGraphRow>(
    key: 'complaintParetoCount',
    label: locale.pick(ja: '異常のパレート図(件数)', en: 'Anomaly Pareto (count)'),
    kind: GraphKind.barLine,
    dateField: 'occurentAt',
    fetch: _fetchKinds(client),
    build: (period, rows) =>
        complaintParetoContent(rows, locale, byCost: false),
  ),
  RowGraphSource<ComplaintKindGraphRow>(
    key: 'complaintParetoCost',
    label: locale.pick(ja: '異常のパレート図(コスト)', en: 'Anomaly Pareto (cost)'),
    kind: GraphKind.barLine,
    dateField: 'occurentAt',
    fetch: _fetchKinds(client),
    build: (period, rows) => complaintParetoContent(rows, locale, byCost: true),
  ),
  RowGraphSource<ComplaintRateGraphRow>(
    key: 'complaintRateCount',
    label: locale.pick(ja: '異常率(品目の件数)', en: 'Anomaly rate (items)'),
    kind: GraphKind.boxLine,
    dateField: 'period',
    dateOnly: true,
    fetch: _fetchRates(client),
    build: (period, rows) =>
        complaintRateContent(period, rows, locale, byCost: false),
  ),
  RowGraphSource<ComplaintRateGraphRow>(
    key: 'complaintRateCost',
    label: locale.pick(ja: '異常率(コスト)', en: 'Anomaly rate (cost)'),
    kind: GraphKind.boxLine,
    dateField: 'period',
    dateOnly: true,
    fetch: _fetchRates(client),
    build: (period, rows) =>
        complaintRateContent(period, rows, locale, byCost: true),
  ),
  // 種類別(品目の明細に対応づく種類だけ。発注明細 = 受入の異常、作業指示 = 作業実績の異常)
  ..._rateSources(
    client,
    locale,
    isPurchase: true,
    keyPart: 'Purchase',
    label: locale.pick(ja: '発注明細(受入)', en: 'Purchase (receipt)'),
  ),
  ..._rateSources(
    client,
    locale,
    isPurchase: false,
    keyPart: 'Work',
    label: locale.pick(ja: '作業指示(作業実績)', en: 'Work order (work record)'),
  ),
];

List<IGraphSource> _rateSources(
  GraphQLClient client,
  GraphLocale locale, {
  required bool isPurchase,
  required String keyPart,
  required String label,
}) => [
  for (final byCost in [false, true])
    RowGraphSource<ComplaintRateGraphRow>(
      key: 'complaintRate$keyPart${byCost ? 'Cost' : 'Count'}',
      label: locale.pick(
        ja: '異常率 $label(${byCost ? 'コスト' : '品目の件数'})',
        en: 'Anomaly rate $label (${byCost ? 'cost' : 'items'})',
      ),
      kind: GraphKind.boxLine,
      dateField: 'period',
      dateOnly: true,
      fetch: _fetchRates(client, isPurchase: isPurchase),
      build: (period, rows) =>
          complaintRateContent(period, rows, locale, byCost: byCost),
    ),
];
