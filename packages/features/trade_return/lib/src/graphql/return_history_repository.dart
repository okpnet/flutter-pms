import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:return_model/return_model.dart';

import '../entities/return_history_definition.dart';
import 'return_operation_repositories.dart';

/// 返品の履歴の台帳の取得元(GraphQL 版。読み取り専用。DB のビュー `v_return_history`)。
///
/// 1 行 = 返品明細。伝票の返品日・相手先・区分の向き(`receive`)は、ビューが DB でつなぐ。
/// 返品日の新しい順の並べ替え・ページ分け・絞り込み(品目・相手先・向き)も DB で行う。
/// 検索窓の文字(コード・理由・シンボル・品目コード・品目の名称と読みの部分一致)と列の並べ替えも DB へ渡す(`query`。台帳が全件に満たないときだけ使われる)。
/// 区分の名称だけ、返品区分の選択肢の取得元(`ReturnKindRepository`)から引く。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class ReturnHistoryRepository implements IQueryableEntityRepository {
  ReturnHistoryRepository(this._client, this._kinds);

  final GraphQLClient _client;

  /// 返品区分の取得元(顧客から・仕入先へ。どちらも引く)。
  final List<ReturnKindRepository> _kinds;

  @override
  EntityDefinition get definition => returnHistoryDefinition;

  Future<EntityPage> _read(int first, int offset, {Input$VReturnHistoryFilter? filter, List<Enum$VReturnHistoriesOrderBy>? orderBy}) async {
    final result = await _client.query$ReturnHistoryPageRead(
      Options$Query$ReturnHistoryPageRead(
        variables: Variables$Query$ReturnHistoryPageRead(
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
    final nodes = (result.parsedData?.allVReturnHistories?.nodes ?? const <Query$ReturnHistoryPageRead$allVReturnHistories$nodes?>[])
        .whereType<Query$ReturnHistoryPageRead$allVReturnHistories$nodes>()
        .toList();
    final total = result.parsedData?.allVReturnHistories?.totalCount ?? nodes.length;
    if (nodes.isEmpty) return EntityPage(const [], total: total);
    // 区分の名称
    final kindName = <String, String>{};
    for (final k in _kinds) {
      for (final r in await k.find(take: 200)) {
        kindName[r.id] = r.valueOf('name');
      }
    }
    final records = [
      for (final n in nodes)
        EntityRecord(
          id: n.transReturnDetailId,
          values: {
            'return_at': _date(n.returnAt),
            'code': n.code ?? '',
            'receive': n.receive == true ? flagOn : '',
            'return_kind': kindName[n.returnKindId] ?? '',
            'stakeholder': n.stakeholderId ?? '',
            'item': n.itemId ?? '',
            'quantity': _number(n.quantity),
            'replacement': n.replacement == true ? flagOn : '',
            'reason': n.reason ?? '',
          },
        ),
    ];
    return EntityPage(records, total: total);
  }

  static final _defaultOrder = [
    Enum$VReturnHistoriesOrderBy.RETURN_AT_DESC,
    Enum$VReturnHistoriesOrderBy.TRANS_RETURN_DETAIL_ID_DESC,
  ];

  /// 列(項目のキー)の並べ替え。DB に無い列(区分の名称・相手先・品目の名称)は、既定の並べ替えのまま。
  static List<Enum$VReturnHistoriesOrderBy>? _orderFor(String? key, bool ascending) {
    final order = switch (key) {
      'return_at' => ascending ? Enum$VReturnHistoriesOrderBy.RETURN_AT_ASC : Enum$VReturnHistoriesOrderBy.RETURN_AT_DESC,
      'code' => ascending ? Enum$VReturnHistoriesOrderBy.CODE_ASC : Enum$VReturnHistoriesOrderBy.CODE_DESC,
      'receive' => ascending ? Enum$VReturnHistoriesOrderBy.RECEIVE_ASC : Enum$VReturnHistoriesOrderBy.RECEIVE_DESC,
      'quantity' => ascending ? Enum$VReturnHistoriesOrderBy.QUANTITY_ASC : Enum$VReturnHistoriesOrderBy.QUANTITY_DESC,
      'replacement' => ascending ? Enum$VReturnHistoriesOrderBy.REPLACEMENT_ASC : Enum$VReturnHistoriesOrderBy.REPLACEMENT_DESC,
      'reason' => ascending ? Enum$VReturnHistoriesOrderBy.REASON_ASC : Enum$VReturnHistoriesOrderBy.REASON_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$VReturnHistoriesOrderBy.TRANS_RETURN_DETAIL_ID_DESC];
  }

  static String _date(Object? v) {
    final s = v == null ? '' : '$v';
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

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

  /// 品目(`item`)・相手先(`stakeholder`)・向き(`receive`)の絞り込みと、検索窓の文字(コード・理由・シンボルの部分一致)・
  /// 列の並べ替えを DB へ渡す。ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    String? id(String key) {
      final v = query.filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final item = id('item');
    final stakeholder = id('stakeholder');
    final receive = query.filter['receive'];
    final word = query.keyword.trim();
    final page = await _read(
      query.take,
      query.skip,
      filter: Input$VReturnHistoryFilter(
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        stakeholderId: stakeholder == null ? null : Input$UUIDFilter(equalTo: stakeholder),
        receive: receive == null ? null : Input$BooleanFilter(equalTo: receive == flagOn),
        or: word.isEmpty
            ? null
            : [
                Input$VReturnHistoryFilter(code: Input$StringFilter(includesInsensitive: word)),
                Input$VReturnHistoryFilter(reason: Input$StringFilter(includesInsensitive: word)),
                Input$VReturnHistoryFilter(symbol: Input$StringFilter(includesInsensitive: word)),
                Input$VReturnHistoryFilter(itemSearchText: Input$StringFilter(includesInsensitive: word)),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where((e) => e.key != 'item' && e.key != 'stakeholder' && e.key != 'receive');
    return EntityPage([
      for (final r in page.records)
        if (rest.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(
    1,
    0,
    filter: Input$VReturnHistoryFilter(transReturnDetailId: Input$UUIDFilter(equalTo: id)),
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
