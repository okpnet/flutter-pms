import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:production_plan_model/production_plan_model.dart';

/// 作業指示の 1 行。グラフ用(完了予定の日時つき)。
class WorkPlanGraphRow {
  const WorkPlanGraphRow({
    required this.deadline,
    required this.plannedQuantity,
    required this.workQuantity,
  });

  /// 完了予定(`deadline`)。
  final DateTime? deadline;
  final double plannedQuantity;
  final double workQuantity;
}

/// 作業指示の進捗率のグラフ(箱ひげ+ライン)。箱ひげは行ごとの進捗率(実績数量 ÷ 計画数量)の分布、折れ線は全体の進捗率。
GraphContent workPlanProgressContent(
  GraphPeriod period,
  List<WorkPlanGraphRow> rows,
  GraphLocale locale,
) => ratioBoxLine<WorkPlanGraphRow>(
  period: period,
  rows: rows,
  dateOf: (r) => r.deadline,
  numeratorOf: (r) => r.workQuantity,
  denominatorOf: (r) => r.plannedQuantity,
  lineLabel: locale.pick(ja: '全体の進捗率', en: 'Overall progress'),
  boxLabel: locale.pick(ja: '行ごとの偏差', en: 'Spread per row'),
  valueAxisName: locale.pick(ja: '進捗率(%)', en: 'Progress (%)'),
);

GraphRowFetch<WorkPlanGraphRow> _fetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$WorkPlanDeliveryCompliancePageRead(
      Options$Query$WorkPlanDeliveryCompliancePageRead(
        variables: Variables$Query$WorkPlanDeliveryCompliancePageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVWorkPlanDeliveryCompliances;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$WorkPlanDeliveryCompliancePageRead$allVWorkPlanDeliveryCompliances$nodes
                >())
          WorkPlanGraphRow(
            deadline: n.deadline,
            plannedQuantity: graphNum(n.plannedQuantity),
            workQuantity: graphNum(n.workQuantity),
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、生産計画のグラフの元(進捗率)。
List<IGraphSource> productionPlanGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [
  RowGraphSource<WorkPlanGraphRow>(
    key: 'workPlanProgress',
    label: locale.pick(ja: '作業指示の進捗率', en: 'Work plan progress'),
    kind: GraphKind.boxLine,
    dateField: 'deadline',
    fetch: _fetch(client),
    build: (period, rows) => workPlanProgressContent(period, rows, locale),
  ),
];
