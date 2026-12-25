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
/// 抽出条件・並び順は無視する(予定日の新しい順)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class SupplyHistoryRepository implements IEntityRepository {
  SupplyHistoryRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => supplyHistoryDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await _client.query$SupplyDetailBalancePageRead(
      Options$Query$SupplyDetailBalancePageRead(
        variables: Variables$Query$SupplyDetailBalancePageRead(
          first: first,
          offset: offset,
          filter: id == null
              ? null
              : Input$VSupplyDetailBalanceFilter(
                  transSupplyDetailId: Input$UUIDFilter(equalTo: id),
                ),
          orderBy: [Enum$VSupplyDetailBalancesOrderBy.SCHEDULED_AT_DESC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(result.exception);
    final nodes = result.parsedData?.allVSupplyDetailBalances?.nodes ?? const [];
    return [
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
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip);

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
