import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:quality_model/quality_model.dart';

/// 作業指示 1 件の良品率・稼働率の元(DB のビュー `v_work_plan_efficiency`)。
class WorkEfficiencyGraphRow {
  const WorkEfficiencyGraphRow({
    required this.period,
    required this.workQuantity,
    required this.goodQuantity,
    required this.workSeconds,
    required this.productiveSeconds,
  });

  /// 最後の作業実績の終了日。
  final DateTime? period;

  /// 作業数量・良品数量(作業数量 − 異常の数量)。
  final double workQuantity;
  final double goodQuantity;

  /// 作業時間(秒)・稼働の時間(秒。作業時間 − 手直しの時間の推計)。
  final double workSeconds;
  final double productiveSeconds;
}

/// 異常区分ごとの異常率の行(DB のビュー `v_complaint_rate_series`)。分母の行と、分子(異常)の行。
class ComplaintSeriesGraphRow {
  const ComplaintSeriesGraphRow({
    required this.date,
    required this.isDenominator,
    required this.quantity,
  });

  final DateTime? date;

  /// 分母の行か(false は分子 = 異常の行)。
  final bool isDenominator;

  /// 件数または数量。
  final double quantity;
}

/// 良品率(箱ひげ+ライン)。折れ線は区切りごとの全体の率(良品数量の合計 ÷ 作業数量の合計)、箱は作業指示ごとの率の分布。
GraphContent goodRateContent(
  GraphPeriod period,
  List<WorkEfficiencyGraphRow> rows,
  GraphLocale locale,
) => ratioBoxLine<WorkEfficiencyGraphRow>(
  period: period,
  rows: rows,
  dateOf: (r) => r.period,
  numeratorOf: (r) => r.goodQuantity,
  denominatorOf: (r) => r.workQuantity,
  lineLabel: locale.pick(ja: '良品率(全体)', en: 'Good rate (overall)'),
  boxLabel: locale.pick(ja: '作業指示ごとの率', en: 'Rate per work order'),
  valueAxisName: locale.pick(ja: '良品率(%)', en: 'Good rate (%)'),
);

/// 稼働率(箱ひげ+ライン)。稼働の時間 = 作業時間 − 手直しの時間。手直しの時間は、注文数を超えた数量にかかった時間の推計
/// (1 個あたりの作業時間 × 超過数量)。折れ線は区切りごとの全体の率。
GraphContent operatingRateContent(
  GraphPeriod period,
  List<WorkEfficiencyGraphRow> rows,
  GraphLocale locale,
) => ratioBoxLine<WorkEfficiencyGraphRow>(
  period: period,
  rows: rows,
  dateOf: (r) => r.period,
  numeratorOf: (r) => r.productiveSeconds,
  denominatorOf: (r) => r.workSeconds,
  lineLabel: locale.pick(
    ja: '稼働率(全体。手直しは推計)',
    en: 'Operating rate (overall, rework estimated)',
  ),
  boxLabel: locale.pick(ja: '作業指示ごとの率', en: 'Rate per work order'),
  valueAxisName: locale.pick(ja: '稼働率(%)', en: 'Operating rate (%)'),
);

/// 異常区分ごとの異常率(バー+ライン)。棒は区切りごとの異常の件数(数量)、折れ線は異常率(%。右の軸)=
/// 異常の合計 ÷ 分母の合計。
GraphContent complaintSeriesContent(
  GraphPeriod period,
  List<ComplaintSeriesGraphRow> rows,
  GraphLocale locale, {
  required String kindLabel,
}) {
  DateTime? dateOf(ComplaintSeriesGraphRow r) => r.date;
  final complaints = sumByBucket(
    period,
    rows,
    dateOf,
    (r) => r.isDenominator ? 0 : r.quantity,
  );
  final base = sumByBucket(
    period,
    rows,
    dateOf,
    (r) => r.isDenominator ? r.quantity : 0,
  );
  return BarLineContent(
    data: BarLineData(
      categories: period.bucketLabels,
      stacks: [
        GraphSeries(
          label: locale.pick(ja: '$kindLabelの異常', en: '$kindLabel anomalies'),
          values: complaints,
        ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: '異常率(%)', en: 'Anomaly rate (%)'),
        values: [
          for (var i = 0; i < complaints.length; i++)
            base[i] > 0 ? complaints[i] / base[i] * 100 : 0,
        ],
      ),
    ),
    valueAxisName: locale.pick(ja: '件数・数量', en: 'Count / quantity'),
    lineAxisName: locale.pick(ja: '異常率(%)', en: 'Anomaly rate (%)'),
  );
}

GraphRowFetch<WorkEfficiencyGraphRow> _fetchEfficiency(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$WorkPlanEfficiencyPageRead(
      Options$Query$WorkPlanEfficiencyPageRead(
        variables: Variables$Query$WorkPlanEfficiencyPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVWorkPlanEfficiencies;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$WorkPlanEfficiencyPageRead$allVWorkPlanEfficiencies$nodes
                >())
          WorkEfficiencyGraphRow(
            period: parseGraphDate(n.period),
            workQuantity: graphNum(n.workQuantity),
            goodQuantity: graphNum(n.goodQuantity),
            workSeconds: graphNum(n.workSeconds),
            productiveSeconds: graphNum(n.productiveSeconds),
          ),
      ],
    );
  };
}

/// [kindField] は区分の列(`isOrder` など)。その区分だけに絞る。
GraphRowFetch<ComplaintSeriesGraphRow> _fetchSeries(
  GraphQLClient client,
  String kindField,
) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$ComplaintRateSeriesPageRead(
      Options$Query$ComplaintRateSeriesPageRead(
        variables: Variables$Query$ComplaintRateSeriesPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': {
            ...filter,
            kindField: {'equalTo': true},
          },
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVComplaintRateSeries;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$ComplaintRateSeriesPageRead$allVComplaintRateSeries$nodes
                >())
          ComplaintSeriesGraphRow(
            date: parseGraphDate(n.eventDate),
            isDenominator: n.isDenominator ?? false,
            quantity: graphNum(n.quantity),
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、良品率・稼働率と、異常区分ごとの異常率の元。
List<IGraphSource> rateGraphSources(GraphQLClient client, GraphLocale locale) {
  final kinds = <(String, String, String, String)>[
    ('Order', 'isOrder', '受注', 'Order'),
    ('Process', 'isProcess', '工程', 'Process'),
    ('Equipment', 'isEquipment', '設備', 'Equipment'),
    ('Visiter', 'isVisiter', 'ロット', 'Lot'),
    ('Stakeholder', 'isStakeholder', '利害関係者', 'Stakeholder'),
  ];
  return [
    RowGraphSource<WorkEfficiencyGraphRow>(
      key: 'goodRate',
      label: locale.pick(ja: '良品率', en: 'Good rate'),
      kind: GraphKind.boxLine,
      dateField: 'period',
      dateOnly: true,
      fetch: _fetchEfficiency(client),
      build: (period, rows) => goodRateContent(period, rows, locale),
    ),
    RowGraphSource<WorkEfficiencyGraphRow>(
      key: 'operatingRate',
      label: locale.pick(ja: '稼働率(手直しは推計)', en: 'Operating rate'),
      kind: GraphKind.boxLine,
      dateField: 'period',
      dateOnly: true,
      fetch: _fetchEfficiency(client),
      build: (period, rows) => operatingRateContent(period, rows, locale),
    ),
    for (final (key, field, ja, en) in kinds)
      RowGraphSource<ComplaintSeriesGraphRow>(
        key: 'complaintRateKind$key',
        label: locale.pick(
          ja: '異常率($jaの異常)',
          en: 'Anomaly rate ($en anomalies)',
        ),
        kind: GraphKind.barLine,
        dateField: 'eventDate',
        dateOnly: true,
        fetch: _fetchSeries(client, field),
        build: (period, rows) => complaintSeriesContent(
          period,
          rows,
          locale,
          kindLabel: locale.pick(ja: ja, en: en),
        ),
      ),
  ];
}
