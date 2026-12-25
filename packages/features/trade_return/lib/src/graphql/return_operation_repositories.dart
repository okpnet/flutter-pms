import 'package:data_strategist/lib.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:return_model/return_model.dart';

import '../entities/trade_return_definitions.dart';
import 'return_history_repository.dart';

/// 返品の取得元(GraphQL 版)。返品の入力画面(受注側・発注側)と、返品区分の選択肢。
///
/// アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる。
List<IEntityRepository> tradeReturnRepositories(GraphQLClient client) {
  final language = LanguageCodeResolver(client);
  final context = ReturnContextReader(client);
  final receiveKinds = ReturnKindRepository(
    returnKindDefinition(returnKindReceiveKey),
    client,
    language,
    receive: true,
  );
  final sendKinds = ReturnKindRepository(
    returnKindDefinition(returnKindSendKey),
    client,
    language,
    receive: false,
  );
  return [
    for (final side in TradeSide.values)
      ReturnRegisterRepository(
        returnOperationDefinition(side),
        side,
        client,
        context,
      ),
    receiveKinds,
    sendKinds,
    ReturnHistoryRepository(client, [receiveKinds, sendKinds]),
  ];
}

/// 明細 → 伝票 → 相手先を引く(返品のモデル `return_model` の読み込み)。
class ReturnContextReader extends TradeContextSource {
  ReturnContextReader(this._client);

  final GraphQLClient _client;

  @override
  Future<TradeContext> readOrder(String detailId) async {
    final d = await _client.query$ReturnOrderDetailContextPageRead(
      Options$Query$ReturnOrderDetailContextPageRead(
        variables: Variables$Query$ReturnOrderDetailContextPageRead(
          first: 1,
          filter: Input$TransOrderDetailFilter(
            transOrderDetailId: Input$UUIDFilter(equalTo: detailId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(d.exception);
    final detail = d.parsedData?.allTransOrderDetails?.nodes.firstOrNull;
    if (detail == null) throw TradeContextSource.missing(detailId);
    final h = await _client.query$ReturnOrderContextPageRead(
      Options$Query$ReturnOrderContextPageRead(
        variables: Variables$Query$ReturnOrderContextPageRead(
          first: 1,
          filter: Input$TransOrderFilter(
            transOrderId: Input$UUIDFilter(equalTo: detail.transOrderId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(h.exception);
    final header = h.parsedData?.allTransOrders?.nodes.firstOrNull;
    final stakeholder = header?.stakeholderId;
    if (stakeholder == null) throw TradeContextSource.missing(detail.transOrderId);
    return TradeContext(
      headerId: detail.transOrderId,
      itemId: detail.itemId,
      stakeholderId: stakeholder,
    );
  }

  @override
  Future<TradeContext> readPurchase(String detailId) async {
    final d = await _client.query$ReturnPurchaseDetailContextPageRead(
      Options$Query$ReturnPurchaseDetailContextPageRead(
        variables: Variables$Query$ReturnPurchaseDetailContextPageRead(
          first: 1,
          filter: Input$TransPurchaseDetailFilter(
            transPurchaseDetailId: Input$UUIDFilter(equalTo: detailId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(d.exception);
    final detail = d.parsedData?.allTransPurchaseDetails?.nodes.firstOrNull;
    if (detail == null) throw TradeContextSource.missing(detailId);
    final h = await _client.query$ReturnPurchaseContextPageRead(
      Options$Query$ReturnPurchaseContextPageRead(
        variables: Variables$Query$ReturnPurchaseContextPageRead(
          first: 1,
          filter: Input$TransPurchaseFilter(
            transPurchaseId: Input$UUIDFilter(equalTo: detail.transPurchaseId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(h.exception);
    final header = h.parsedData?.allTransPurchases?.nodes.firstOrNull;
    final stakeholder = header?.stakeholderId;
    if (stakeholder == null) throw TradeContextSource.missing(detail.transPurchaseId);
    return TradeContext(
      headerId: detail.transPurchaseId,
      itemId: detail.itemId,
      stakeholderId: stakeholder,
    );
  }
}

/// 返品の登録(DB の関数 `return_register`)。保存すると、1 回の呼び出しで伝票・明細が作られる。
///
/// 顧客からの返品(受注側)は、返品区分が受け取り(`receive` = true)の区分だけを選べる。
/// 仕入先・外注先への返品(発注側)は、`receive` = false の区分だけ。向きの違反は DB が `OPR02` で止める。
/// 仕入先・外注先への返品は、ロット(同じ品目。任意)を選ぶと、そのロットから払い出す(`lot_id`)。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class ReturnRegisterRepository extends AppendOnlyOperationRepository {
  ReturnRegisterRepository(
    super.definition,
    this.side,
    this._client,
    this._context,
  );

  final TradeSide side;
  final GraphQLClient _client;
  final ReturnContextReader _context;

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final detailId = record.valueOf('target').split(':').last;
    final ctx = await _context.read(side, detailId);
    final reason = record.valueOf('reason');
    final lot = record.valueOf('lot');
    final detail = <String, Object?>{
      'item_id': ctx.itemId,
      'quantity': record.valueOf('quantity'),
      'replacement': record.valueOf('replacement') == flagOn,
      // 仕入先・外注先への返品は、選んだロットから払い出す(DB の関数が払い出し、返品につなぐ)
      if (side == TradeSide.purchase && lot.isNotEmpty) 'lot_id': lot,
      switch (side) {
        TradeSide.order => 'order_detail_id',
        TradeSide.purchase => 'purchase_detail_id',
      }: detailId,
    };
    final r = await _client.mutate$ReturnRegisterPageCall(
      Options$Mutation$ReturnRegisterPageCall(
        variables: Variables$Mutation$ReturnRegisterPageCall(
          pReturnKindId: record.valueOf('return_kind'),
          pStakeholderId: ctx.stakeholderId,
          pDetails: [detail],
          pOrderId: side == TradeSide.order ? ctx.headerId : null,
          pPurchaseId: side == TradeSide.purchase ? ctx.headerId : null,
          pReason: reason.isEmpty ? null : reason,
        ),
      ),
    );
    checkOperation(r.exception);
    final id = r.parsedData?.returnRegister?.transReturn?.transReturnId;
    if (id == null) {
      throw const OperationFailure('OPR01', '返品が登録されませんでした');
    }
    return EntityRecord(id: id, values: record.values);
  }
}

/// 返品区分の選択肢(読み取り専用)。[receive] が true なら顧客からの返品の区分、false なら仕入先・外注先への区分だけ。
///
/// 向きは DB の boolean の列(`receive`)で絞る(コードで分岐しない)。
class ReturnKindRepository implements IEntityRepository {
  ReturnKindRepository(
    this.definition,
    this._client,
    this._language, {
    required this.receive,
  });

  @override
  final EntityDefinition definition;
  final GraphQLClient _client;
  final LanguageCodeResolver _language;
  final bool receive;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async {
    final r = await _client.query$ReturnKindPageRead(
      Options$Query$ReturnKindPageRead(
        variables: Variables$Query$ReturnKindPageRead(
          first: take,
          offset: skip == 0 ? null : skip,
          filter: Input$MstrReturnKindFilter(
            receive: Input$BooleanFilter(equalTo: receive),
          ),
          languageCodeId: await _language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    return [
      for (final n
          in r.parsedData?.allMstrReturnKinds?.nodes ??
              const <Query$ReturnKindPageRead$allMstrReturnKinds$nodes?>[])
        if (n != null)
          EntityRecord(
            id: n.mstrReturnKindId,
            values: {
              'code': n.code,
              'name': dictionaryNameOf(n.toJson()['labels']),
            },
          ),
    ];
  }

  @override
  Future<EntityRecord?> findById(String id) async =>
      (await find(take: 200)).where((r) => r.id == id).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');
}
