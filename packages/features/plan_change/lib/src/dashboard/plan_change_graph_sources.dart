import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:plan_change_model/plan_change_model.dart';

/// 計画変更の 1 行。グラフ用。分類は、ビュー(`v_plan_change`)の boolean の列で決める(コード値で判定しない)。
class PlanChangeGraphRow {
  const PlanChangeGraphRow({
    required this.changeAt,
    required this.isCancel,
    required this.isChange,
    required this.isStop,
    required this.isUnreflected,
  });

  final DateTime? changeAt;

  /// キャンセル(`is_cancel`)。
  final bool isCancel;

  /// 数量・納期の変更(`is_quantity_change`・`is_date_change`・`is_postpone`・`is_advance` のどれか)。
  final bool isChange;

  /// 停止・再開(`is_stop`・`is_resume` のどれか)。
  final bool isStop;

  /// MRP に未反映(`is_unreflected`)。
  final bool isUnreflected;
}

/// 計画変更の件数のグラフ(バー+ライン)。棒は区切りごとの件数を種類(キャンセル・変更・停止/再開)で積み上げ、
/// 折れ線は MRP に未反映の件数(同じ軸)。
GraphContent planChangeContent(
  GraphPeriod period,
  List<PlanChangeGraphRow> rows,
  GraphLocale locale,
) {
  DateTime? dateOf(PlanChangeGraphRow r) => r.changeAt;
  List<double> count(bool Function(PlanChangeGraphRow) test) =>
      sumByBucket(period, rows, dateOf, (r) => test(r) ? 1 : 0);
  return BarLineContent(
    data: BarLineData(
      categories: period.bucketLabels,
      stacks: [
        GraphSeries(
          label: locale.pick(ja: 'キャンセル', en: 'Cancel'),
          values: count((r) => r.isCancel),
        ),
        GraphSeries(
          label: locale.pick(ja: '数量・納期の変更', en: 'Quantity / date change'),
          values: count((r) => r.isChange),
        ),
        GraphSeries(
          label: locale.pick(ja: '停止・再開', en: 'Stop / resume'),
          values: count((r) => r.isStop),
        ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: 'MRP 未反映', en: 'Not reflected in MRP'),
        values: count((r) => r.isUnreflected),
      ),
      sharedAxis: true,
    ),
    valueAxisName: locale.pick(ja: '件数', en: 'Count'),
  );
}

/// 言語コードの ID(読み込みの必須の条件)。最初の 1 回だけ引く。
class _LanguageId {
  _LanguageId(this.client, this.code);

  final GraphQLClient client;
  final String code;
  Future<String>? _id;

  Future<String> get id => _id ??= _load();

  Future<String> _load() async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query { allSharedLanguageCodes(first: 20, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ??
        const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == code.toLowerCase()) {
        return '${n['sharedLanguageCodeId']}';
      }
    }
    throw StateError('言語コード $code が見つかりません');
  }
}

GraphRowFetch<PlanChangeGraphRow> _fetch(
  GraphQLClient client,
  GraphLocale locale,
) {
  final language = _LanguageId(client, locale.languageCode);
  return ({required first, required offset, required filter}) async {
    final result = await client.query$PlanChangePageRead(
      Options$Query$PlanChangePageRead(
        variables: Variables$Query$PlanChangePageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
          'languageCodeId': await language.id,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVPlanChanges;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<Query$PlanChangePageRead$allVPlanChanges$nodes>())
          PlanChangeGraphRow(
            changeAt: n.changeAt,
            isCancel: n.isCancel ?? false,
            isChange:
                (n.isQuantityChange ?? false) ||
                (n.isDateChange ?? false) ||
                (n.isPostpone ?? false) ||
                (n.isAdvance ?? false),
            isStop: (n.isStop ?? false) || (n.isResume ?? false),
            isUnreflected: n.isUnreflected ?? false,
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、計画変更のグラフの元。
List<IGraphSource> planChangeGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [
  RowGraphSource<PlanChangeGraphRow>(
    key: 'planChanges',
    label: locale.pick(ja: '計画変更', en: 'Plan changes'),
    kind: GraphKind.barLine,
    dateField: 'changeAt',
    fetch: _fetch(client, locale),
    build: (period, rows) => planChangeContent(period, rows, locale),
  ),
];
