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
/// 返品日の新しい順(DB で並べ、伝票を 50 件ずつ読んで、ページ分けする。抽出条件・並び順は無視する)。
///
/// パターン: Adapter(明細と伝票の行 → 画面の [EntityRecord])
class ReturnHistoryRepository implements IEntityRepository {
  ReturnHistoryRepository(this._client, this._kinds);

  final GraphQLClient _client;

  /// 返品区分の取得元(顧客から・仕入先へ。どちらも引く)。
  final List<ReturnKindRepository> _kinds;

  @override
  EntityDefinition get definition => returnHistoryDefinition;

  /// 伝票を返品日の新しい順に [_headerPage] 件ずつ DB から取り、その伝票の明細だけを引いて、
  /// [skip] 行を飛ばして [take] 行そろうまで続ける(全件を読まない)。
  Future<List<EntityRecord>> _read({required int take, int skip = 0, String? detailId}) async {
    final kindName = <String, String>{};
    final kindReceive = <String, bool>{};
    for (final k in _kinds) {
      for (final r in await k.find(take: 200)) {
        kindName[r.id] = r.valueOf('name');
        kindReceive[r.id] = k.receive;
      }
    }
    final out = <EntityRecord>[];
    var seen = 0;
    var offset = 0;
    while (out.length < take) {
      final heads = await _client.query$ReturnPageRead(
        Options$Query$ReturnPageRead(
          variables: Variables$Query$ReturnPageRead(
            first: _headerPage,
            offset: offset,
            orderBy: [Enum$TransReturnsOrderBy.RETURN_AT_DESC, Enum$TransReturnsOrderBy.PRIMARY_KEY_DESC],
          ),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      final he = heads.exception;
      if (he != null) throw he;
      final headNodes = (heads.parsedData?.allTransReturns?.nodes ?? const <Query$ReturnPageRead$allTransReturns$nodes?>[])
          .whereType<Query$ReturnPageRead$allTransReturns$nodes>()
          .toList();
      if (headNodes.isEmpty) break;
      final byId = {for (final h in headNodes) h.transReturnId: h};
      final details = await _client.query$ReturnDetailPageRead(
        Options$Query$ReturnDetailPageRead(
          variables: Variables$Query$ReturnDetailPageRead(
            first: 100000,
            filter: Input$TransReturnDetailFilter(
              transReturnId: Input$UUIDFilter($in: byId.keys.toList()),
              transReturnDetailId: detailId == null ? null : Input$UUIDFilter(equalTo: detailId),
            ),
          ),
          fetchPolicy: FetchPolicy.noCache,
        ),
      );
      final de = details.exception;
      if (de != null) throw de;
      final detailNodes = (details.parsedData?.allTransReturnDetails?.nodes ?? const [])
          .whereType<Query$ReturnDetailPageRead$allTransReturnDetails$nodes>()
          .toList();
      // 伝票の順(返品日の新しい順)に明細をならべる
      final order = {for (var i = 0; i < headNodes.length; i++) headNodes[i].transReturnId: i};
      detailNodes.sort((x, y) => (order[x.transReturnId] ?? 0).compareTo(order[y.transReturnId] ?? 0));
      for (final d in detailNodes) {
        final h = byId[d.transReturnId];
        if (h == null) continue;
        if (seen++ < skip) continue;
        if (out.length >= take) break;
        out.add(
          EntityRecord(
            id: d.transReturnDetailId,
            values: {
              'return_at': _date(h.returnAt),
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
        );
      }
      if (headNodes.length < _headerPage) break;
      offset += _headerPage;
    }
    return out;
  }

  static const _headerPage = 50;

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
    return _read(take: take, skip: skip);
  }

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(take: 1, detailId: id)).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}
