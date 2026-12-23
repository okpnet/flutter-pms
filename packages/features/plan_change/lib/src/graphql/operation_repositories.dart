import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';

import '../entities/plan_change_definitions.dart';
import 'cancel_open_actions.dart';

/// 未処置一覧の行の操作の実体(`actreqrelease` など)の取得元。保存すると、DB の関数を呼び、計画変更が追記される。
///
/// 台帳・編集・削除は無い(追記のみ。R3)。一覧は常に空、1件の取得は null。保存は新規だけで、成功すると追記された
/// 計画変更の ID を持つ [EntityRecord] を返す。対象(`target`)は、未処置一覧の行の id(`種類:UUID`)から UUID だけを取る。
/// DB の失敗(errcode)は、数量の誤りを項目のエラー、それ以外を種類つきの失敗(`EntityFailureException`)にして、画面が多言語の文にする。
/// 知らない errcode は、そのまま投げる(画面は「保存に失敗しました」)。
///
/// パターン: Adapter(画面の [EntityRecord] と、DB の関数の呼び出しを変換する)
List<IEntityRepository> operationRepositories(GraphQLClient client) {
  final actions = CancelOpenActions(client);
  return [
    for (final d in planChangeDefinitions.where(
      (d) => _operations.containsKey(d.key),
    ))
      _OperationRepository(d, actions, _operations[d.key]!),
  ];
}

typedef _Operation =
    Future<CancelOpenActionResult> Function(
      CancelOpenActions actions,
      _Input input,
    );

class _Input {
  const _Input(
    this.target,
    this.quantity,
    this.container,
    this.location,
    this.reason, {
    this.changeReason,
    this.settlementKind,
    this.settlementAmount,
    this.orderDetail,
    this.newDate,
  });

  final String target;
  final String quantity;
  final String? container;
  final String? location;
  final String? settlementKind;
  final String? settlementAmount;
  final String? orderDetail;
  final String? newDate;
  final String? reason;
  final String? changeReason;
}

/// 実体のキー → 呼び出し。
final Map<String, _Operation> _operations = {
  'actreqrelease': (a, i) => a.releaseInventoryRequest(
    i.target,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actreqhold': (a, i) => a.holdInventoryRequest(
    i.target,
    containerId: i.container!,
    locationId: i.location,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actlotrelease': (a, i) =>
      a.releaseLot(i.target, changeReasonId: i.changeReason, reason: i.reason),
  'actlothold': (a, i) => a.holdLot(
    i.target,
    containerId: i.container!,
    locationId: i.location,
    quantity: i.quantity.isEmpty ? null : i.quantity,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actlotscrap': (a, i) => a.scrapLot(
    i.target,
    quantity: i.quantity,
    locationId: i.location,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actlotdeliver': (a, i) => a.deliverLot(
    i.target,
    quantity: i.quantity,
    locationId: i.location,
    settlementKindId: i.settlementKind,
    settlementAmount: i.settlementAmount,
    orderDetailId: i.orderDetail,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actshipcancel': (a, i) => a.cancelShippingOrderDetail(
    i.target,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actpurcancel': (a, i) => a.cancelPurchaseDetail(
    i.target,
    quantity: i.quantity,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actordercancel': (a, i) => a.cancelOrderDetail(
    i.target,
    quantity: i.quantity,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actorderstop': (a, i) => a.setOrderDetailStop(
    i.target,
    stop: true,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actorderresume': (a, i) => a.setOrderDetailStop(
    i.target,
    stop: false,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actpurstop': (a, i) => a.setPurchaseDetailStop(
    i.target,
    stop: true,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actpurresume': (a, i) => a.setPurchaseDetailStop(
    i.target,
    stop: false,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actpurchange': (a, i) => a.changePurchaseDetailPeriod(
    i.target,
    newPeriod: i.newDate!,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actorderchange': (a, i) => a.changeOrderDetailDeadline(
    i.target,
    newDeadline: i.newDate!,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actopsstop': (a, i) => a.setOperationsPlanStop(
    i.target,
    stop: true,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actopsresume': (a, i) => a.setOperationsPlanStop(
    i.target,
    stop: false,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
  'actopsdiscontinue': (a, i) => a.discontinueOperationsPlan(
    i.target,
    changeReasonId: i.changeReason,
    reason: i.reason,
  ),
};

class _OperationRepository implements IEntityRepository {
  _OperationRepository(this.definition, this._actions, this._operation);

  @override
  final EntityDefinition definition;
  final CancelOpenActions _actions;
  final _Operation _operation;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];

  @override
  Future<EntityRecord?> findById(String id) async => null;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 追記のみの操作です');

  /// 未処置一覧の行の id(`種類:UUID`)から UUID を取る。
  static String targetOf(String rowId) =>
      rowId.substring(rowId.lastIndexOf(':') + 1);

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    if (record.id.isNotEmpty) {
      throw UnsupportedError('${definition.key}: 追記のみの操作です(更新できません)');
    }
    final container = record.valueOf('container');
    final location = record.valueOf('location');
    final reason = record.valueOf('reason');
    // 精算は、区分と金額をそろえて入れる(どちらか一方だけは、項目のエラー)
    final kind = record.valueOf('settlement_kind');
    final amount = record.valueOf('settlement_amount');
    if (definition.fields.any((f) => f.key == 'settlement_kind') &&
        kind.isEmpty != amount.isEmpty) {
      throw EntityValidationException({
        if (kind.isEmpty) 'settlement_kind': EntityFieldError.required,
        if (amount.isEmpty) 'settlement_amount': EntityFieldError.required,
      });
    }
    try {
      final result = await _operation(
        _actions,
        _Input(
          targetOf(record.valueOf('target')),
          record.valueOf('quantity'),
          container.isEmpty ? null : container,
          location.isEmpty ? null : location,
          reason.isEmpty ? null : reason,
          changeReason: record.valueOf('change_reason').isEmpty
              ? null
              : record.valueOf('change_reason'),
          settlementKind: kind.isEmpty ? null : kind,
          settlementAmount: amount.isEmpty ? null : amount,
          orderDetail: record.valueOf('order_detail').isEmpty
              ? null
              : record.valueOf('order_detail'),
          newDate: record.valueOf('new_date').isEmpty
              ? null
              : record.valueOf('new_date'),
        ),
      );
      return EntityRecord(id: result.planChangeId, values: record.values);
    } on CancelOpenActionException catch (e) {
      // OPR02: 数量・引数が不正(0 以下・残や在庫を超える)。数量の項目があれば、項目のエラーにする
      if (e.errcode == 'OPR02' &&
          definition.fields.any((f) => f.key == 'quantity')) {
        throw const EntityValidationException({
          'quantity': EntityFieldError.aboveMaximum,
        });
      }
      final kind = switch (e.errcode) {
        'OPR01' => EntityFailureKind.notFound,
        'OPR02' => EntityFailureKind.invalidInput,
        // 担当者・マスタが無い / 今の状態では実行できない
        'OPR00' || 'OPR03' => EntityFailureKind.notAllowed,
        'VIS05' => EntityFailureKind.noLocation,
        'NETWORK' => EntityFailureKind.unavailable,
        _ => null,
      };
      if (kind == null) rethrow;
      throw EntityFailureException(kind);
    }
  }
}
