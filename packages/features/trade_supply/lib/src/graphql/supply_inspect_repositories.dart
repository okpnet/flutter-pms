import 'package:data_strategist/lib.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:supply_model/supply_model.dart';

import '../entities/supply_inspect_definitions.dart';
import 'supply_receive_repositories.dart' show numberText;

/// 顧客支給の受入(検品の前。DB の関数 `supply_receive_hold`)。仮止めで入庫し、支給明細につなぐ。
///
/// 数量が 0 以下・支給明細・入庫先のコンテナが空は、DB へ送らず項目のエラー。未受入を超える数量は DB が OPR02 で止め、数量のエラー。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class SupplyReceiveHoldRepository extends AppendOnlyOperationRepository {
  SupplyReceiveHoldRepository(this._client) : super(supplyHoldDefinition);

  final GraphQLClient _client;

  @override
  String? get quantityKey => 'quantity';

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final supplyDetail = record.valueOf('supply_detail');
    final qty = num.tryParse(record.valueOf('quantity')) ?? 0;
    final container = record.valueOf('container');
    final remarks = record.valueOf('remarks').trim();
    final errors = <String, EntityFieldError>{
      if (supplyDetail.isEmpty) 'supply_detail': EntityFieldError.required,
      if (qty <= 0) 'quantity': EntityFieldError.notAboveMinimum,
      if (container.isEmpty) 'container': EntityFieldError.required,
    };
    if (errors.isNotEmpty) throw EntityValidationException(errors);
    final r = await _client.mutate$SupplyReceiveHoldPageCall(
      Options$Mutation$SupplyReceiveHoldPageCall(
        variables: Variables$Mutation$SupplyReceiveHoldPageCall(
          pSupplyDetailId: supplyDetail,
          pQty: '$qty',
          pContainerId: container,
          pRemarks: remarks.isEmpty ? null : remarks,
        ),
      ),
    );
    checkOperation(r.exception);
    final lot = r.parsedData?.supplyReceiveHold?.transVisiter;
    if (lot == null) {
      throw const OperationFailure('OPR01', '受け入れが登録されませんでした');
    }
    return EntityRecord(id: lot.transVisiterId, values: record.values);
  }
}

/// 顧客支給の検品(DB の関数 `supply_inspect`)。合格の数量だけ仮止めを外し、残りは不合格として支給異常を登録する。
///
/// ロットが空・合格の数量が空(0 は全部不合格)・ロットの数量を超える・不合格(残り)があるのに理由が空は、DB へ送らず項目のエラー。
/// ロットの数量は、検品待ちのロットの取得元([SupplyInspectableRepository])から引く。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class SupplyInspectRepository extends AppendOnlyOperationRepository {
  SupplyInspectRepository(this._client, this._lots) : super(supplyInspectDefinition);

  final GraphQLClient _client;
  final SupplyInspectableRepository _lots;

  @override
  String? get quantityKey => 'pass_quantity';

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final lotId = record.valueOf('lot');
    final rawPass = record.valueOf('pass_quantity').trim();
    final pass = num.tryParse(rawPass);
    final reason = record.valueOf('reason').trim();
    final errors = <String, EntityFieldError>{};
    if (lotId.isEmpty) errors['lot'] = EntityFieldError.required;
    if (rawPass.isEmpty) {
      errors['pass_quantity'] = EntityFieldError.required;
    } else if (pass == null) {
      errors['pass_quantity'] = EntityFieldError.invalidNumber;
    } else if (pass < 0) {
      errors['pass_quantity'] = EntityFieldError.belowMinimum;
    }
    if (errors.isEmpty) {
      final lot = await _lots.findById(lotId);
      final total = num.tryParse(lot?.valueOf('quantity') ?? '');
      if (total == null) {
        errors['lot'] = EntityFieldError.required;
      } else if (pass! > total) {
        errors['pass_quantity'] = EntityFieldError.aboveMaximum;
      } else if (pass < total && reason.isEmpty) {
        errors['reason'] = EntityFieldError.required;
      }
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);
    final r = await _client.mutate$SupplyInspectPageCall(
      Options$Mutation$SupplyInspectPageCall(
        variables: Variables$Mutation$SupplyInspectPageCall(
          pVisiterId: lotId,
          pPassQty: '$pass',
          pReason: reason.isEmpty ? null : reason,
        ),
      ),
    );
    checkOperation(r.exception);
    final out = r.parsedData?.supplyInspect?.results?.firstOrNull;
    if (out == null) {
      throw const OperationFailure('OPR01', '検品が登録されませんでした');
    }
    return EntityRecord(
      id: out.passVisiterId ?? out.failVisiterId ?? lotId,
      values: record.values,
    );
  }
}

/// 検品待ちのロットの取得元(読み取り専用。DB のビュー `v_supply_inspectable`)。
///
/// 選択画面(`EntityPickerDestination`)の絞り込み(受注明細)は、画面側が行の項目で絞る。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class SupplyInspectableRepository implements IEntityRepository {
  SupplyInspectableRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => supplyInspectableDefinition;

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await _client.query$SupplyInspectablePageRead(
      Options$Query$SupplyInspectablePageRead(
        variables: Variables$Query$SupplyInspectablePageRead(
          first: first,
          offset: offset,
          filter: id == null
              ? null
              : Input$VSupplyInspectableFilter(transVisiterId: Input$UUIDFilter(equalTo: id)),
          orderBy: [Enum$VSupplyInspectablesOrderBy.SYMBOL_ASC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(result.exception);
    final nodes = result.parsedData?.allVSupplyInspectables?.nodes ?? const [];
    return [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.transVisiterId,
            values: {
              'symbol': n.symbol ?? '',
              'item': n.itemId ?? '',
              'quantity': numberText(n.quantity),
              'order_detail': n.transOrderDetailId ?? '',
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
