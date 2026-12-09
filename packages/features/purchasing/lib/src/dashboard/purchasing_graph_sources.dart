import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:purchasing_model/purchasing_model.dart';

/// 発注金額の 1 行。グラフ用(日付つき)。
class PurchaseAmountGraphRow {
  const PurchaseAmountGraphRow({
    required this.date,
    required this.purchaseAmount,
    required this.receivedAmount,
  });

  /// 期間の日(`period`)。
  final DateTime? date;
  final double purchaseAmount;
  final double receivedAmount;
}

/// 発注納期遵守状況の 1 行。グラフ用(日付つき)。
class PurchaseComplianceGraphRow {
  const PurchaseComplianceGraphRow({
    required this.date,
    required this.onTime,
    required this.late,
  });

  final DateTime? date;
  final double onTime;
  final double late;
}

/// 発注のグラフ(バー+ライン)。棒は入荷済み・未入荷の積み上げ、折れ線は発注金額の合計(同じ軸)。
GraphContent purchaseAmountContent(
  GraphPeriod period,
  List<PurchaseAmountGraphRow> rows,
  GraphLocale locale,
) {
  DateTime? dateOf(PurchaseAmountGraphRow r) => r.date;
  final received = sumByBucket(period, rows, dateOf, (r) => r.receivedAmount);
  final ordered = sumByBucket(period, rows, dateOf, (r) => r.purchaseAmount);
  return BarLineContent(
    data: BarLineData(
      categories: period.bucketLabels,
      stacks: [
        GraphSeries(
          label: locale.pick(ja: '入荷済み', en: 'Received'),
          values: received,
        ),
        GraphSeries(
          label: locale.pick(ja: '未入荷', en: 'Not received'),
          values: [
            for (var i = 0; i < received.length; i++)
              (ordered[i] - received[i]).clamp(0, double.infinity).toDouble(),
          ],
        ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: '発注金額', en: 'Ordered'),
        values: ordered,
      ),
      sharedAxis: true,
    ),
    valueAxisName: locale.pick(ja: '金額', en: 'Amount'),
  );
}

/// 発注納期遵守率のグラフ(箱ひげ+ライン)。
GraphContent purchaseComplianceContent(
  GraphPeriod period,
  List<PurchaseComplianceGraphRow> rows,
  GraphLocale locale,
) => ratioBoxLine<PurchaseComplianceGraphRow>(
  period: period,
  rows: rows,
  dateOf: (r) => r.date,
  numeratorOf: (r) => r.onTime,
  denominatorOf: (r) => r.onTime + r.late,
  lineLabel: locale.pick(ja: '全体の遵守率', en: 'Overall rate'),
  boxLabel: locale.pick(ja: '行ごとの偏差', en: 'Spread per row'),
  valueAxisName: locale.pick(ja: '遵守率(%)', en: 'On-time rate (%)'),
);

GraphRowFetch<PurchaseAmountGraphRow> _amountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$PurchaseAmountPageRead(
      Options$Query$PurchaseAmountPageRead(
        variables: Variables$Query$PurchaseAmountPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVPurchaseAmounts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$PurchaseAmountPageRead$allVPurchaseAmounts$nodes
                >())
          PurchaseAmountGraphRow(
            date: parseGraphDate(n.period),
            purchaseAmount: graphNum(n.purchaseAmount),
            receivedAmount: graphNum(n.receivedAmount),
          ),
      ],
    );
  };
}

GraphRowFetch<PurchaseComplianceGraphRow> _complianceFetch(
  GraphQLClient client,
) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$PurchaseDeliveryCompliancePageRead(
      Options$Query$PurchaseDeliveryCompliancePageRead(
        variables: Variables$Query$PurchaseDeliveryCompliancePageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVPurchaseDeliveryCompliances;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$PurchaseDeliveryCompliancePageRead$allVPurchaseDeliveryCompliances$nodes
                >())
          PurchaseComplianceGraphRow(
            date: parseGraphDate(n.period),
            onTime: n.onTimeCount?.toDouble() ?? 0,
            late: n.lateCount?.toDouble() ?? 0,
          ),
      ],
    );
  };
}

/// 受入実績の金額(基準通貨。DB のビュー `v_purchase_rec_amount` が検収日のレートで換算済み)。
GraphRowFetch<BaseAmountGraphRow> _receiptAmountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$PurchaseRecAmountGraphPageRead(
      Options$Query$PurchaseRecAmountGraphPageRead(
        variables: Variables$Query$PurchaseRecAmountGraphPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVPurchaseRecAmounts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$PurchaseRecAmountGraphPageRead$allVPurchaseRecAmounts$nodes
                >())
          BaseAmountGraphRow(
            date: n.receiveAt,
            amountBase: n.amountBase == null ? null : graphNum(n.amountBase),
            provisional: n.provisional ?? false,
          ),
      ],
    );
  };
}

/// 発注明細の金額(基準通貨の目安。DB のビュー `v_purchase_detail_amount` が最新のレートで換算済み。納期の日で並べる)。
GraphRowFetch<BaseAmountGraphRow> _orderedAmountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$PurchaseDetailAmountGraphPageRead(
      Options$Query$PurchaseDetailAmountGraphPageRead(
        variables: Variables$Query$PurchaseDetailAmountGraphPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVPurchaseDetailAmounts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$PurchaseDetailAmountGraphPageRead$allVPurchaseDetailAmounts$nodes
                >())
          BaseAmountGraphRow(
            date: parseGraphDate(n.period),
            amountBase: n.amountBase == null ? null : graphNum(n.amountBase),
            provisional: n.provisional ?? false,
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、購買のグラフの元(発注・発注納期遵守率・受入金額(基準通貨))。
List<IGraphSource> purchasingGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [
  RowGraphSource<PurchaseAmountGraphRow>(
    key: 'purchaseAmount',
    label: locale.pick(ja: '発注', en: 'Purchasing'),
    kind: GraphKind.barLine,
    dateField: 'period',
    dateOnly: true,
    fetch: _amountFetch(client),
    build: (period, rows) => purchaseAmountContent(period, rows, locale),
  ),
  RowGraphSource<PurchaseComplianceGraphRow>(
    key: 'purchaseCompliance',
    label: locale.pick(ja: '発注納期遵守率', en: 'Purchase on-time rate'),
    kind: GraphKind.boxLine,
    dateField: 'period',
    dateOnly: true,
    fetch: _complianceFetch(client),
    build: (period, rows) => purchaseComplianceContent(period, rows, locale),
  ),
  RowGraphSource<BaseAmountGraphRow>(
    key: 'purchaseOrderAmountBase',
    label: locale.pick(
      ja: '発注金額(基準通貨・目安)',
      en: 'Ordered amount (base currency, estimate)',
    ),
    kind: GraphKind.barLine,
    dateField: 'period',
    dateOnly: true,
    fetch: _orderedAmountFetch(client),
    build: (period, rows) => baseAmountContent(
      period,
      rows,
      locale,
      confirmedLabel: locale.pick(
        ja: '発注金額(目安)',
        en: 'Ordered amount (estimate)',
      ),
    ),
  ),
  RowGraphSource<BaseAmountGraphRow>(
    key: 'receiptAmountBase',
    label: locale.pick(ja: '受入金額(基準通貨)', en: 'Received amount (base currency)'),
    kind: GraphKind.barLine,
    dateField: 'receiveAt',
    fetch: _receiptAmountFetch(client),
    build: (period, rows) => baseAmountContent(
      period,
      rows,
      locale,
      confirmedLabel: locale.pick(ja: '受入金額', en: 'Received amount'),
    ),
  ),
];
