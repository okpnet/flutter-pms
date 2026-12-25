import 'package:cost_model/cost_model.dart';
import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';

import '../entities/lot_picker_definitions.dart';

/// ロットの選択の取得元(GraphQL 版。読み取り専用)。アプリ(`pms_app` の `graphql_overrides.dart`)が
/// `entityRepositoryOverridesProvider` に渡す。
List<IEntityRepository> lotPickerRepositories(GraphQLClient client) => [
  LotPickRepository(client),
];

/// 在庫のあるロットの取得元(DB のビュー `v_visiter_valuation`)。
///
/// 品目・数量・仮止め・社外の所有・譲渡は DB の列(boolean)をそのまま写す。
/// 品目の絞り込み・検索窓の文字(シンボル・品目コード・品目の名称と読みの部分一致)・列の並べ替えは DB へ渡す(`query`。台帳が全件に満たないときだけ使われる)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class LotPickRepository implements IQueryableEntityRepository {
  LotPickRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => lotPickDefinition;

  Future<EntityPage> _read(
    int first,
    int offset, {
    Input$VVisiterValuationFilter? filter,
    List<Enum$VVisiterValuationsOrderBy>? orderBy,
  }) async {
    final result = await _client.query$CostVisiterValuationPageRead(
      Options$Query$CostVisiterValuationPageRead(
        variables: Variables$Query$CostVisiterValuationPageRead(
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
    final connection = result.parsedData?.allVVisiterValuations;
    final nodes = connection?.nodes ?? const [];
    final records = [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.transVisiterId,
            values: {
              'symbol': n.symbol ?? '',
              'item': n.itemId ?? '',
              'quantity': _number(n.quantity),
              'held': n.held == true ? flagOn : '',
              'external_owned': n.externalOwned == true ? flagOn : '',
              'transferred': n.transferred == true ? flagOn : '',
            },
          ),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$VVisiterValuationsOrderBy.SYMBOL_ASC,
    Enum$VVisiterValuationsOrderBy.TRANS_VISITER_ID_ASC,
  ];

  /// 列(項目のキー)の並べ替え。DB に無い列(品目の名称など)は、既定のまま。
  static List<Enum$VVisiterValuationsOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'symbol' => asc ? Enum$VVisiterValuationsOrderBy.SYMBOL_ASC : Enum$VVisiterValuationsOrderBy.SYMBOL_DESC,
      'quantity' => asc ? Enum$VVisiterValuationsOrderBy.QUANTITY_ASC : Enum$VVisiterValuationsOrderBy.QUANTITY_DESC,
      'held' => asc ? Enum$VVisiterValuationsOrderBy.HELD_ASC : Enum$VVisiterValuationsOrderBy.HELD_DESC,
      'external_owned' => asc ? Enum$VVisiterValuationsOrderBy.EXTERNAL_OWNED_ASC : Enum$VVisiterValuationsOrderBy.EXTERNAL_OWNED_DESC,
      'transferred' => asc ? Enum$VVisiterValuationsOrderBy.TRANSFERRED_ASC : Enum$VVisiterValuationsOrderBy.TRANSFERRED_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$VVisiterValuationsOrderBy.TRANS_VISITER_ID_ASC];
  }

  /// DB の numeric(文字列)を、画面の数値の形にする(小数の 0 は省く)。
  static String _number(String? v) {
    if (v == null || v.isEmpty) return '';
    final n = num.tryParse(v);
    if (n == null) return v;
    return n == n.roundToDouble() ? '${n.round()}' : '$n';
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

  /// 品目(`item`)の絞り込みと、検索窓の文字(シンボル・品目コード・品目の名称と読み)・列の並べ替えを DB へ渡す。ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    final item = query.filter['item'];
    final word = query.keyword.trim();
    final page = await _read(
      query.take,
      query.skip,
      filter: Input$VVisiterValuationFilter(
        itemId: item == null || item.isEmpty ? null : Input$UUIDFilter(equalTo: item),
        or: word.isEmpty
            ? null
            : [
                Input$VVisiterValuationFilter(symbol: Input$StringFilter(includesInsensitive: word)),
                Input$VVisiterValuationFilter(itemSearchText: Input$StringFilter(includesInsensitive: word)),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where((e) => e.key != 'item');
    return EntityPage([
      for (final r in page.records)
        if (rest.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(
    1,
    0,
    filter: Input$VVisiterValuationFilter(transVisiterId: Input$UUIDFilter(equalTo: id)),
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
