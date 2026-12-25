import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:sales_model/sales_model.dart';

import '../entities/shipping_history_definition.dart';

/// 出荷実績の履歴の台帳の取得元(GraphQL 版。読み取り専用。DB のビュー `v_shipping_record_amount`)。
///
/// 通貨・レート・換算は DB の列をそのまま写す。抽出条件・並び順は無視する(出荷日の新しい順)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class ShippingHistoryRepository implements IEntityRepository {
  ShippingHistoryRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => shipHistoryDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await _client.query$ShippingRecordLedgerPageRead(
      Options$Query$ShippingRecordLedgerPageRead(
        variables: Variables$Query$ShippingRecordLedgerPageRead(
          first: first,
          offset: offset,
          filter: id == null
              ? null
              : Input$VShippingRecordAmountFilter(
                  transShippingOrderDetailRecordId: Input$UUIDFilter(equalTo: id),
                ),
          orderBy: [Enum$VShippingRecordAmountsOrderBy.SHIPPING_DATE_DESC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes = result.parsedData?.allVShippingRecordAmounts?.nodes ?? const [];
    return [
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
  }) => _read(take, skip);

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(1, 0, id: id)).firstOrNull;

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
