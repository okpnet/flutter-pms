import 'package:data_strategist/lib.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:supply_model/supply_model.dart';

import '../entities/supply_receive_definitions.dart';

/// 顧客支給の受入・検品の登録(DB の関数 `supply_receive`)。保存すると、1 回の呼び出しで、
/// 合格は入庫、不合格は支給異常を登録して仮止めで入庫する。入庫したロットは支給明細につなぐ。
///
/// 合格・不合格のどちらも 0 のとき、合格の数量のエラー。入れた数量に必要な項目(入庫先・不合格の理由)が空のときは、その項目のエラー
/// (DB へ送らない)。未受入を超える数量などは、DB が OPR02 で止め、合格の数量のエラーになる。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class SupplyReceiveRepository extends AppendOnlyOperationRepository {
  SupplyReceiveRepository(this._client) : super(supplyReceiveDefinition);

  final GraphQLClient _client;

  @override
  String? get quantityKey => 'pass_quantity';

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final supplyDetail = record.valueOf('supply_detail');
    final pass = num.tryParse(record.valueOf('pass_quantity')) ?? 0;
    final fail = num.tryParse(record.valueOf('fail_quantity')) ?? 0;
    final container = record.valueOf('container');
    final failContainer = record.valueOf('fail_container');
    final reason = record.valueOf('reason');
    final errors = <String, EntityFieldError>{
      if (supplyDetail.isEmpty) 'supply_detail': EntityFieldError.required,
      if (pass <= 0 && fail <= 0) 'pass_quantity': EntityFieldError.notAboveMinimum,
      if (pass > 0 && container.isEmpty) 'container': EntityFieldError.required,
      if (fail > 0 && failContainer.isEmpty)
        'fail_container': EntityFieldError.required,
      if (fail > 0 && reason.trim().isEmpty) 'reason': EntityFieldError.required,
    };
    if (errors.isNotEmpty) throw EntityValidationException(errors);
    final r = await _client.mutate$SupplyReceivePageCall(
      Options$Mutation$SupplyReceivePageCall(
        variables: Variables$Mutation$SupplyReceivePageCall(
          pSupplyDetailId: supplyDetail,
          pPassQty: pass > 0 ? '$pass' : null,
          pContainerId: pass > 0 ? container : null,
          pFailQty: fail > 0 ? '$fail' : null,
          pFailContainerId: fail > 0 ? failContainer : null,
          pReason: fail > 0 ? reason : null,
        ),
      ),
    );
    checkOperation(r.exception);
    final out = r.parsedData?.supplyReceive?.results?.firstOrNull;
    if (out == null) {
      throw const OperationFailure('OPR01', '受け入れが登録されませんでした');
    }
    return EntityRecord(
      id: out.passVisiterId ?? out.failVisiterId ?? supplyDetail,
      values: record.values,
    );
  }
}

/// 受け入れられる支給明細の取得元(読み取り専用。DB のビュー `v_supply_detail_balance`)。
///
/// 受け取る支給(`receive = true`)で、未受入が残っているものだけを読む(条件は取得元の固定。判定は DB の列)。
/// 選択画面(`EntityPickerDestination`)の絞り込み(受注明細)は、画面側が行の項目で絞る。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class SupplyReceivableRepository implements IEntityRepository {
  SupplyReceivableRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => supplyReceivableDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await _client.query$SupplyDetailBalancePageRead(
      Options$Query$SupplyDetailBalancePageRead(
        variables: Variables$Query$SupplyDetailBalancePageRead(
          first: first,
          offset: offset,
          filter: Input$VSupplyDetailBalanceFilter(
            receive: Input$BooleanFilter(equalTo: true),
            remainingQuantity: Input$BigFloatFilter(greaterThan: '0'),
            transSupplyDetailId: id == null
                ? null
                : Input$UUIDFilter(equalTo: id),
          ),
          orderBy: [Enum$VSupplyDetailBalancesOrderBy.SYMBOL_ASC],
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
              'symbol': n.symbol ?? '',
              'item': n.itemId ?? '',
              'order_detail': n.transOrderDetailId ?? '',
              'scheduled_at': n.scheduledAt == null
                  ? ''
                  : n.scheduledAt!.toIso8601String().substring(0, 10),
              'quantity': numberText(n.quantity),
              'linked_lot_quantity': numberText(n.linkedLotQuantity),
              'remaining_quantity': numberText(n.remainingQuantity),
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

/// DB の numeric(文字列)を、画面の数値の形にする(小数の 0 は省く)。
String numberText(String? v) {
  if (v == null || v.isEmpty) return '';
  final n = num.tryParse(v);
  if (n == null) return v;
  return n == n.roundToDouble() ? '${n.round()}' : '$n';
}
