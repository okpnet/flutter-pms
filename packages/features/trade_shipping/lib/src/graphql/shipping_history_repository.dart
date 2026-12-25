import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:sales_model/sales_model.dart';

import '../entities/shipping_history_definition.dart';

/// 出荷実績の履歴の台帳の取得元(GraphQL 版。読み取り専用。DB のビュー `v_shipping_record_amount`)。
///
/// 通貨・レート・換算は DB の列をそのまま写す。出荷日の新しい順。
/// 検索窓の文字(シンボル・品目コード・品目の名称と読みの部分一致)・列の並べ替え・絞り込み(顧客・品目)も DB へ渡す(`query`。台帳が全件に満たないときだけ使われる)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class ShippingHistoryRepository implements IQueryableEntityRepository {
  ShippingHistoryRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => shipHistoryDefinition;

  Future<EntityPage> _read(
    int first,
    int offset, {
    Input$VShippingRecordAmountFilter? filter,
    List<Enum$VShippingRecordAmountsOrderBy>? orderBy,
  }) async {
    final result = await _client.query$ShippingRecordLedgerPageRead(
      Options$Query$ShippingRecordLedgerPageRead(
        variables: Variables$Query$ShippingRecordLedgerPageRead(
          first: first,
          offset: offset,
          filter: filter,
          orderBy: orderBy ?? _defaultOrder,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final connection = result.parsedData?.allVShippingRecordAmounts;
    final nodes = connection?.nodes ?? const [];
    final records = [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.transShippingOrderDetailRecordId,
            values: {
              'shipping_date': _date(n.shippingDate),
              'symbol': n.symbol ?? '',
              'customer': n.customerId ?? '',
              'item': n.itemId ?? '',
              'quantity': numberText(n.shippingQuantity),
              'amount': numberText(n.amount),
              'amount_base': numberText(n.amountBase),
              'currency_symbol': n.currencySymbol ?? '',
              'rate_provisional': n.provisional == true ? flagOn : '',
              'order_detail': n.transOrderDetailId ?? '',
            },
          ),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$VShippingRecordAmountsOrderBy.SHIPPING_DATE_DESC,
    Enum$VShippingRecordAmountsOrderBy.TRANS_SHIPPING_ORDER_DETAIL_RECORD_ID_DESC,
  ];

  /// 列(項目のキー)の並べ替え。DB に無い列(顧客・品目の名称など)は、既定のまま。
  static List<Enum$VShippingRecordAmountsOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'shipping_date' => asc ? Enum$VShippingRecordAmountsOrderBy.SHIPPING_DATE_ASC : Enum$VShippingRecordAmountsOrderBy.SHIPPING_DATE_DESC,
      'symbol' => asc ? Enum$VShippingRecordAmountsOrderBy.SYMBOL_ASC : Enum$VShippingRecordAmountsOrderBy.SYMBOL_DESC,
      'quantity' => asc ? Enum$VShippingRecordAmountsOrderBy.SHIPPING_QUANTITY_ASC : Enum$VShippingRecordAmountsOrderBy.SHIPPING_QUANTITY_DESC,
      'amount' => asc ? Enum$VShippingRecordAmountsOrderBy.AMOUNT_ASC : Enum$VShippingRecordAmountsOrderBy.AMOUNT_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$VShippingRecordAmountsOrderBy.TRANS_SHIPPING_ORDER_DETAIL_RECORD_ID_DESC];
  }

  static String _date(Object? v) {
    final s = v == null ? '' : '$v';
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => (await _read(take, skip)).records;

  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async =>
      (await query(EntityQuery(filter: filter, take: take))).records;

  /// 顧客(`customer`)・品目(`item`)の絞り込みと、検索窓の文字(シンボル・品目コード・品目の名称と読み)・列の並べ替えを DB へ渡す。ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    String? id(String key) {
      final v = query.filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final customer = id('customer');
    final item = id('item');
    final word = query.keyword.trim();
    final page = await _read(
      query.take,
      query.skip,
      filter: Input$VShippingRecordAmountFilter(
        customerId: customer == null ? null : Input$UUIDFilter(equalTo: customer),
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        or: word.isEmpty
            ? null
            : [
                Input$VShippingRecordAmountFilter(symbol: Input$StringFilter(includesInsensitive: word)),
                Input$VShippingRecordAmountFilter(itemSearchText: Input$StringFilter(includesInsensitive: word)),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where((e) => e.key != 'customer' && e.key != 'item');
    return EntityPage([
      for (final r in page.records)
        if (rest.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(
    1,
    0,
    filter: Input$VShippingRecordAmountFilter(transShippingOrderDetailRecordId: Input$UUIDFilter(equalTo: id)),
  )).records.firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}

/// DB の numeric(文字列)を、画面の数値の形にする(小数の 0 は省く)。
String numberText(String? v) {
  if (v == null || v.isEmpty) return '';
  final n = num.tryParse(v);
  if (n == null) return v;
  return n == n.roundToDouble() ? '${n.round()}' : '$n';
}
