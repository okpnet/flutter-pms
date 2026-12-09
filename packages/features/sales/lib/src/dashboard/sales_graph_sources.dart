import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:sales_model/sales_model.dart';

/// 売り上げ実績の 1 行(納期の日 × 顧客 × 品目 × 出荷済み)。グラフ用(日付つき)。
class SalesAmountGraphRow {
  const SalesAmountGraphRow({
    required this.date,
    required this.orderAmount,
    required this.shippedAmount,
    required this.orderDetailCount,
  });

  /// 納期の日(`delivery_date`)。
  final DateTime? date;
  final double orderAmount;
  final double shippedAmount;
  final double orderDetailCount;
}

/// 出荷納期遵守状況の 1 行。グラフ用(日付つき)。
class ShippingComplianceGraphRow {
  const ShippingComplianceGraphRow({
    required this.date,
    required this.onTime,
    required this.late,
  });

  /// 納期の日(`delivery_date`)。
  final DateTime? date;
  final double onTime;
  final double late;
}

/// 売上のグラフ(バー+ライン)。棒は納期の日ごとの金額(出荷済み・未出荷の積み上げ)、折れ線は受注明細の件数(右の軸)。
/// 金額は DB のビュー(`v_sales_record`)の値のまま(相手先の通貨のまま。換算しない)。
GraphContent salesAmountContent(
  GraphPeriod period,
  List<SalesAmountGraphRow> rows,
  GraphLocale locale,
) {
  DateTime? dateOf(SalesAmountGraphRow r) => r.date;
  final shipped = sumByBucket(period, rows, dateOf, (r) => r.shippedAmount);
  final ordered = sumByBucket(period, rows, dateOf, (r) => r.orderAmount);
  return BarLineContent(
    data: BarLineData(
      categories: period.bucketLabels,
      stacks: [
        GraphSeries(
          label: locale.pick(ja: '出荷済み', en: 'Shipped'),
          values: shipped,
        ),
        GraphSeries(
          label: locale.pick(ja: '未出荷', en: 'Not shipped'),
          values: [
            for (var i = 0; i < shipped.length; i++)
              (ordered[i] - shipped[i]).clamp(0, double.infinity).toDouble(),
          ],
        ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: '受注明細数', en: 'Order lines'),
        values: sumByBucket(period, rows, dateOf, (r) => r.orderDetailCount),
      ),
    ),
    valueAxisName: locale.pick(ja: '金額', en: 'Amount'),
    lineAxisName: locale.pick(ja: '件数', en: 'Lines'),
  );
}

/// 出荷納期遵守率のグラフ(箱ひげ+ライン)。箱ひげは行ごとの遵守率(遵守 ÷ (遵守 + 遅延))の分布、折れ線は全体の遵守率。
GraphContent shippingComplianceContent(
  GraphPeriod period,
  List<ShippingComplianceGraphRow> rows,
  GraphLocale locale,
) => ratioBoxLine<ShippingComplianceGraphRow>(
  period: period,
  rows: rows,
  dateOf: (r) => r.date,
  numeratorOf: (r) => r.onTime,
  denominatorOf: (r) => r.onTime + r.late,
  lineLabel: locale.pick(ja: '全体の遵守率', en: 'Overall rate'),
  boxLabel: locale.pick(ja: '行ごとの偏差', en: 'Spread per row'),
  valueAxisName: locale.pick(ja: '遵守率(%)', en: 'On-time rate (%)'),
);

GraphRowFetch<SalesAmountGraphRow> _salesAmountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$SalesRecordPageRead(
      Options$Query$SalesRecordPageRead(
        variables: Variables$Query$SalesRecordPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVSalesRecords;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<Query$SalesRecordPageRead$allVSalesRecords$nodes>())
          SalesAmountGraphRow(
            date: parseGraphDate(n.deliveryDate),
            orderAmount: graphNum(n.orderAmount),
            shippedAmount: graphNum(n.shippedAmount),
            orderDetailCount: n.orderDetailCount?.toDouble() ?? 0,
          ),
      ],
    );
  };
}

GraphRowFetch<ShippingComplianceGraphRow> _shippingComplianceFetch(
  GraphQLClient client,
) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$ShippingDeliveryCompliancePageRead(
      Options$Query$ShippingDeliveryCompliancePageRead(
        variables: Variables$Query$ShippingDeliveryCompliancePageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVShippingDeliveryCompliances;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$ShippingDeliveryCompliancePageRead$allVShippingDeliveryCompliances$nodes
                >())
          ShippingComplianceGraphRow(
            date: parseGraphDate(n.deliveryDate),
            onTime: n.onTimeCount?.toDouble() ?? 0,
            late: n.lateCount?.toDouble() ?? 0,
          ),
      ],
    );
  };
}

/// 出荷実績の金額(基準通貨。DB のビュー `v_shipping_record_amount` が検収日のレートで換算済み)。
GraphRowFetch<BaseAmountGraphRow> _shippingAmountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$ShippingAmountGraphPageRead(
      Options$Query$ShippingAmountGraphPageRead(
        variables: Variables$Query$ShippingAmountGraphPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVShippingRecordAmounts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$ShippingAmountGraphPageRead$allVShippingRecordAmounts$nodes
                >())
          BaseAmountGraphRow(
            date: n.shippingDate,
            amountBase: n.amountBase == null ? null : graphNum(n.amountBase),
            provisional: n.provisional ?? false,
          ),
      ],
    );
  };
}

/// 受注明細の金額(基準通貨の目安。DB のビュー `v_order_detail_amount` が最新のレートで換算済み。納期の日で並べる)。
GraphRowFetch<BaseAmountGraphRow> _orderAmountFetch(GraphQLClient client) {
  return ({required first, required offset, required filter}) async {
    final result = await client.query$OrderAmountGraphPageRead(
      Options$Query$OrderAmountGraphPageRead(
        variables: Variables$Query$OrderAmountGraphPageRead.fromJson({
          'first': first,
          'offset': offset,
          'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    final data = result.parsedData?.allVOrderDetailAmounts;
    if (data == null) return const GraphRowPage(rows: [], totalCount: 0);
    return GraphRowPage(
      totalCount: data.totalCount,
      rows: [
        for (final n
            in data.nodes
                .whereType<
                  Query$OrderAmountGraphPageRead$allVOrderDetailAmounts$nodes
                >())
          BaseAmountGraphRow(
            date: parseGraphDate(n.deliveryDate),
            amountBase: n.amountBase == null ? null : graphNum(n.amountBase),
            provisional: n.provisional ?? false,
          ),
      ],
    );
  };
}

/// アプリが `graphSourcesProvider` へ差し込む、営業のグラフの元(売上・出荷納期遵守率・出荷金額(基準通貨))。
List<IGraphSource> salesGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [
  RowGraphSource<SalesAmountGraphRow>(
    key: 'salesAmount',
    label: locale.pick(ja: '売上', en: 'Sales'),
    kind: GraphKind.barLine,
    dateField: 'deliveryDate',
    dateOnly: true,
    fetch: _salesAmountFetch(client),
    build: (period, rows) => salesAmountContent(period, rows, locale),
  ),
  RowGraphSource<ShippingComplianceGraphRow>(
    key: 'shippingCompliance',
    label: locale.pick(ja: '出荷納期遵守率', en: 'Shipping on-time rate'),
    kind: GraphKind.boxLine,
    dateField: 'deliveryDate',
    dateOnly: true,
    fetch: _shippingComplianceFetch(client),
    build: (period, rows) => shippingComplianceContent(period, rows, locale),
  ),
  RowGraphSource<BaseAmountGraphRow>(
    key: 'orderAmountBase',
    label: locale.pick(
      ja: '受注金額(基準通貨・目安)',
      en: 'Order amount (base currency, estimate)',
    ),
    kind: GraphKind.barLine,
    dateField: 'deliveryDate',
    dateOnly: true,
    fetch: _orderAmountFetch(client),
    build: (period, rows) => baseAmountContent(
      period,
      rows,
      locale,
      confirmedLabel: locale.pick(
        ja: '受注金額(目安)',
        en: 'Order amount (estimate)',
      ),
    ),
  ),
  RowGraphSource<BaseAmountGraphRow>(
    key: 'shippingAmountBase',
    label: locale.pick(ja: '出荷金額(基準通貨)', en: 'Shipped amount (base currency)'),
    kind: GraphKind.barLine,
    dateField: 'shippingDate',
    fetch: _shippingAmountFetch(client),
    build: (period, rows) => baseAmountContent(
      period,
      rows,
      locale,
      confirmedLabel: locale.pick(ja: '出荷金額', en: 'Shipped amount'),
    ),
  ),
];
