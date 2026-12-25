import 'package:entity_operation/entity_operation.dart';
import 'shipping_history_repository.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:sales_model/sales_model.dart';

import '../entities/trade_shipping_definitions.dart';

/// 出荷実績の取得元(GraphQL 版)。アプリ(`pms_app` の `graphql_overrides.dart`)が
/// `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる。
List<IEntityRepository> tradeShippingRepositories(GraphQLClient client) => [
  ShippingRecordRepository(shipRecordDefinition, client),
  ShippingHistoryRepository(client),
];

/// 出荷実績の登録(DB の関数 `shipping_record_register`。1 回の呼び出し = 1 トランザクション)。
///
/// 数量は受注明細の残以下。停止中・全部キャンセル済みは `OPR03`、残の超過・0 以下は `OPR02`(数量の項目のエラー)。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class ShippingRecordRepository extends AppendOnlyOperationRepository {
  ShippingRecordRepository(super.definition, this._client);

  final GraphQLClient _client;

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final detailId = record.valueOf('target').split(':').last;
    final date = record.valueOf('date');
    final remarks = record.valueOf('remarks');
    final r = await _client.mutate$ShippingRecordRegisterPageCall(
      Options$Mutation$ShippingRecordRegisterPageCall(
        variables: Variables$Mutation$ShippingRecordRegisterPageCall(
          pShippingOrderDetailId: detailId,
          pShippingQuantity: record.valueOf('quantity'),
          pShippingDate: date.isEmpty ? null : DateTime.tryParse(date),
          pRemarks: remarks.isEmpty ? null : remarks,
        ),
      ),
    );
    checkOperation(r.exception);
    final id = r
        .parsedData
        ?.shippingRecordRegister
        ?.transShippingOrderDetailRecord
        ?.transShippingOrderDetailRecordId;
    if (id == null) {
      throw const OperationFailure('OPR01', '出荷実績が登録されませんでした');
    }
    return EntityRecord(id: id, values: record.values);
  }
}
