import 'package:data_strategist/lib.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:supply_model/supply_model.dart';

import '../entities/supply_history_definition.dart';
import 'supply_receive_repositories.dart' show numberText;

/// 支給の履歴の台帳の取得元(GraphQL 版。読み取り専用。DB のビュー `v_supply_detail_balance`)。
///
/// 予定・つないだ数量・未受入・今の数量・有償は、ビューの列をそのまま写す。
/// 予定日の新しい順。検索窓の文字(シンボル・品目コード・品目の名称と読みの部分一致)・列の並べ替え・絞り込み(相手先・品目)も DB へ渡す(`query`。台帳が全件に満たないときだけ使われる)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class SupplyHistoryRepository implements IQueryableEntityRepository {
  SupplyHistoryRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => supplyHistoryDefinition;

  Future<EntityPage> _read(
    int first,
    int offset, {
    Input$VSupplyDetailBalanceFilter? filter,
    List<Enum$VSupplyDetailBalancesOrderBy>? orderBy,
  }) async {
    final result = await _client.query$SupplyDetailBalancePageRead(
      Options$Query$SupplyDetailBalancePageRead(
        variables: Variables$Query$SupplyDetailBalancePageRead(
          first: first,
          offset: offset,
          filter: filter,
          orderBy: orderBy ?? _defaultOrder,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(result.exception);
    final connection = result.parsedData?.allVSupplyDetailBalances;
    final nodes = connection?.nodes ?? const [];
    final records = [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.transSupplyDetailId,
            values: {
              'scheduled_at': n.scheduledAt == null
                  ? ''
                  : n.scheduledAt!.toIso8601String().substring(0, 10),
              'symbol': n.symbol ?? '',
              'stakeholder': n.stakeholderId ?? '',
              'item': n.itemId ?? '',
              'receive': n.receive == true ? flagOn : '',
              'counterpart_owns': n.counterpartOwns == true ? flagOn : '',
              'company_owns': n.companyOwns == true ? flagOn : '',
              'quantity': numberText(n.quantity),
              'linked_lot_quantity': numberText(n.linkedLotQuantity),
              'remaining_quantity': numberText(n.remainingQuantity),
              'current_quantity': numberText(n.currentQuantity),
              'paid_supply': n.paidSupply == true ? flagOn : '',
              'paid_by_switch': n.paidBySwitch == true ? flagOn : '',
              'unit_price': numberText(n.unitPrice),
              'paid_amount': numberText(n.paidAmount),
              'order_detail': n.transOrderDetailId ?? '',
              'purchase_detail': n.transPurchaseDetailId ?? '',
            },
          ),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$VSupplyDetailBalancesOrderBy.SCHEDULED_AT_DESC,
    Enum$VSupplyDetailBalancesOrderBy.TRANS_SUPPLY_DETAIL_ID_DESC,
  ];

  /// 列(項目のキー)の並べ替え。DB に無い列(相手先・品目の名称など)は、既定のまま。
  static List<Enum$VSupplyDetailBalancesOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'scheduled_at' => asc ? Enum$VSupplyDetailBalancesOrderBy.SCHEDULED_AT_ASC : Enum$VSupplyDetailBalancesOrderBy.SCHEDULED_AT_DESC,
      'symbol' => asc ? Enum$VSupplyDetailBalancesOrderBy.SYMBOL_ASC : Enum$VSupplyDetailBalancesOrderBy.SYMBOL_DESC,
      'receive' => asc ? Enum$VSupplyDetailBalancesOrderBy.RECEIVE_ASC : Enum$VSupplyDetailBalancesOrderBy.RECEIVE_DESC,
      'quantity' => asc ? Enum$VSupplyDetailBalancesOrderBy.QUANTITY_ASC : Enum$VSupplyDetailBalancesOrderBy.QUANTITY_DESC,
      'linked_lot_quantity' => asc ? Enum$VSupplyDetailBalancesOrderBy.LINKED_LOT_QUANTITY_ASC : Enum$VSupplyDetailBalancesOrderBy.LINKED_LOT_QUANTITY_DESC,
      'remaining_quantity' => asc ? Enum$VSupplyDetailBalancesOrderBy.REMAINING_QUANTITY_ASC : Enum$VSupplyDetailBalancesOrderBy.REMAINING_QUANTITY_DESC,
      'current_quantity' => asc ? Enum$VSupplyDetailBalancesOrderBy.CURRENT_QUANTITY_ASC : Enum$VSupplyDetailBalancesOrderBy.CURRENT_QUANTITY_DESC,
      'paid_supply' => asc ? Enum$VSupplyDetailBalancesOrderBy.PAID_SUPPLY_ASC : Enum$VSupplyDetailBalancesOrderBy.PAID_SUPPLY_DESC,
      'unit_price' => asc ? Enum$VSupplyDetailBalancesOrderBy.UNIT_PRICE_ASC : Enum$VSupplyDetailBalancesOrderBy.UNIT_PRICE_DESC,
      'paid_amount' => asc ? Enum$VSupplyDetailBalancesOrderBy.PAID_AMOUNT_ASC : Enum$VSupplyDetailBalancesOrderBy.PAID_AMOUNT_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$VSupplyDetailBalancesOrderBy.TRANS_SUPPLY_DETAIL_ID_DESC];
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

  /// 相手先(`stakeholder`)・品目(`item`)の絞り込みと、検索窓の文字(シンボル・品目コード・品目の名称と読み)・列の並べ替えを DB へ渡す。ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    String? id(String key) {
      final v = query.filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final stakeholder = id('stakeholder');
    final item = id('item');
    final word = query.keyword.trim();
    final page = await _read(
      query.take,
      query.skip,
      filter: Input$VSupplyDetailBalanceFilter(
        stakeholderId: stakeholder == null ? null : Input$UUIDFilter(equalTo: stakeholder),
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        or: word.isEmpty
            ? null
            : [
                Input$VSupplyDetailBalanceFilter(symbol: Input$StringFilter(includesInsensitive: word)),
                Input$VSupplyDetailBalanceFilter(itemSearchText: Input$StringFilter(includesInsensitive: word)),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where((e) => e.key != 'stakeholder' && e.key != 'item');
    return EntityPage([
      for (final r in page.records)
        if (rest.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(
    1,
    0,
    filter: Input$VSupplyDetailBalanceFilter(transSupplyDetailId: Input$UUIDFilter(equalTo: id)),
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
