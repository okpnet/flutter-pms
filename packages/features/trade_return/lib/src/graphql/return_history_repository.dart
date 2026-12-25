import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:return_model/return_model.dart';

import '../entities/return_history_definition.dart';
import 'return_operation_repositories.dart';

/// 返品の履歴の台帳の取得元(GraphQL 版。読み取り専用)。
///
/// 返品明細(`ReturnDetailPage`)を、伝票(`ReturnPage`)の返品日・相手先・区分とつないで 1 行にする。
/// 区分の名称と向き(`receive`)は、返品区分の選択肢の取得元(`ReturnKindRepository`)から引く。
/// 返品日の新しい順(抽出条件・並び順は無視する)。
///
/// パターン: Adapter(明細と伝票の行 → 画面の [EntityRecord])
class ReturnHistoryRepository implements IEntityRepository {
  ReturnHistoryRepository(this._client, this._kinds);

  final GraphQLClient _client;

  /// 返品区分の取得元(顧客から・仕入先へ。どちらも引く)。
  final List<ReturnKindRepository> _kinds;

  @override
  EntityDefinition get definition => returnHistoryDefinition;

  Future<List<EntityRecord>> _read({String? detailId}) async {
    final details = await _client.query$ReturnDetailPageRead(
      Options$Query$ReturnDetailPageRead(
        variables: Variables$Query$ReturnDetailPageRead(
          first: 100000,
          filter: detailId == null
              ? null
              : Input$TransReturnDetailFilter(
                  transReturnDetailId: Input$UUIDFilter(equalTo: detailId),
                ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final de = details.exception;
    if (de != null) throw de;
    final detailNodes =
        (details.parsedData?.allTransReturnDetails?.nodes ?? const []).whereType<Query$ReturnDetailPageRead$allTransReturnDetails$nodes>().toList();
    if (detailNodes.isEmpty) return const [];
    final heads = await _client.query$ReturnPageRead(
      Options$Query$ReturnPageRead(
        variables: Variables$Query$ReturnPageRead(first: 100000),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final he = heads.exception;
    if (he != null) throw he;
    final byId = {
      for (final h in (heads.parsedData?.allTransReturns?.nodes ?? const <Query$ReturnPageRead$allTransReturns$nodes?>[])
          .whereType<Query$ReturnPageRead$allTransReturns$nodes>())
        h.transReturnId: h,
    };
    // 区分の名称と向き
    final kindName = <String, String>{};
    final kindReceive = <String, bool>{};
    for (final k in _kinds) {
      for (final r in await k.find(take: 200)) {
        kindName[r.id] = r.valueOf('name');
        kindReceive[r.id] = k.receive;
      }
    }
    final rows = <({String at, EntityRecord record})>[];
    for (final d in detailNodes) {
      final h = byId[d.transReturnId];
      if (h == null) continue;
      final at = _date(h.returnAt);
      rows.add((
        at: at,
        record: EntityRecord(
          id: d.transReturnDetailId,
          values: {
            'return_at': at,
            'code': h.code ?? '',
            'receive': kindReceive[h.returnKindId] == true ? flagOn : '',
            'return_kind': kindName[h.returnKindId] ?? '',
            'stakeholder': h.stakeholderId,
            'item': d.itemId,
            'quantity': _number(d.quantity),
            'replacement': d.replacement == true ? flagOn : '',
            'reason': h.reason ?? '',
          },
        ),
      ));
    }
    rows.sort((a, b) => b.at.compareTo(a.at));
    return [for (final r in rows) r.record];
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
  }) async {
    final all = await _read();
    return all.skip(skip).take(take).toList();
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(detailId: id)).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}
