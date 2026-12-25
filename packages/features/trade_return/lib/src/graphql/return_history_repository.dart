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
/// 区分の名称だけ、返品区分の選択肢の取得元(`ReturnKindRepository`)から引く。検索・並べ替えの条件は無視する。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class ReturnHistoryRepository implements IFilterableEntityRepository {
  ReturnHistoryRepository(this._client, this._kinds);

  final GraphQLClient _client;

  /// 返品区分の取得元(顧客から・仕入先へ。どちらも引く)。
  final List<ReturnKindRepository> _kinds;

  @override
  EntityDefinition get definition => returnHistoryDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {Input$VReturnHistoryFilter? filter}) async {
    final result = await _client.query$ReturnHistoryPageRead(
      Options$Query$ReturnHistoryPageRead(
        variables: Variables$Query$ReturnHistoryPageRead(
          first: first,
          offset: offset,
          filter: filter,
          orderBy: [Enum$VReturnHistoriesOrderBy.RETURN_AT_DESC, Enum$VReturnHistoriesOrderBy.TRANS_RETURN_DETAIL_ID_DESC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes = (result.parsedData?.allVReturnHistories?.nodes ?? const <Query$ReturnHistoryPageRead$allVReturnHistories$nodes?>[])
        .whereType<Query$ReturnHistoryPageRead$allVReturnHistories$nodes>()
        .toList();
    if (nodes.isEmpty) return const [];
    // 区分の名称
    final kindName = <String, String>{};
    for (final k in _kinds) {
      for (final r in await k.find(take: 200)) {
        kindName[r.id] = r.valueOf('name');
      }
    }
    return [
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
  }) => _read(take, skip);

  /// 品目(`item`)・相手先(`stakeholder`)・向き(`receive`)の絞り込みを DB へ渡す。ほかの項目は取得後に画面が絞る。
  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async {
    String? id(String key) {
      final v = filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final item = id('item');
    final stakeholder = id('stakeholder');
    final receive = filter['receive'];
    final rows = await _read(
      take,
      0,
      filter: Input$VReturnHistoryFilter(
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        stakeholderId: stakeholder == null ? null : Input$UUIDFilter(equalTo: stakeholder),
        receive: receive == null ? null : Input$BooleanFilter(equalTo: receive == flagOn),
      ),
    );
    return [
      for (final r in rows)
        if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ];
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(
    1,
    0,
    filter: Input$VReturnHistoryFilter(transReturnDetailId: Input$UUIDFilter(equalTo: id)),
  )).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}
