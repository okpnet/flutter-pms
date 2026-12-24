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
/// 抽出条件・並び順は無視する(絞り込み(品目など)と並べ替えは画面側)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class LotPickRepository implements IFilterableEntityRepository {
  LotPickRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => lotPickDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {String? id, String? itemId}) async {
    final result = await _client.query$CostVisiterValuationPageRead(
      Options$Query$CostVisiterValuationPageRead(
        variables: Variables$Query$CostVisiterValuationPageRead(
          first: first,
          offset: offset,
          filter: id == null && itemId == null
              ? null
              : Input$VVisiterValuationFilter(
                  transVisiterId: id == null ? null : Input$UUIDFilter(equalTo: id),
                  itemId: itemId == null ? null : Input$UUIDFilter(equalTo: itemId),
                ),
          orderBy: [Enum$VVisiterValuationsOrderBy.SYMBOL_ASC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes = result.parsedData?.allVVisiterValuations?.nodes ?? const [];
    return [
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
  }) => _read(take, skip);

  /// 品目(`item`)の絞り込みは DB へ渡す(`itemId`)。ほかの項目は取得後に画面が絞る。
  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async {
    final item = filter['item'];
    final rows = await _read(take, 0, itemId: item == null || item.isEmpty ? null : item);
    return [
      for (final r in rows)
        if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ];
  }

  @override
  Future<EntityRecord?> findById(String id) async =>
      (await _read(1, 0, id: id)).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}
