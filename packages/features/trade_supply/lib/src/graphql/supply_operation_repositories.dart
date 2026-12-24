import 'package:data_strategist/lib.dart';
import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:supply_model/supply_model.dart';

import '../entities/trade_supply_definitions.dart';
import 'supply_receive_repositories.dart';

/// 支給の取得元(GraphQL 版)。支給の入力画面(受注側・発注側)。
///
/// アプリ(`pms_app` の `graphql_overrides.dart`)が `entityRepositoryOverridesProvider` に渡すと、サンプルの代わりに使われる。
List<IEntityRepository> tradeSupplyRepositories(GraphQLClient client) {
  final context = SupplyContextReader(client);
  return [
    for (final side in TradeSide.values)
      SupplyRegisterRepository(
        supplyOperationDefinition(side),
        side,
        client,
        context,
      ),
    SupplyLotRepository(client),
    SupplyReceiveRepository(client),
    SupplyReceivableRepository(client),
  ];
}

/// 明細 → 伝票 → 相手先を引く(支給のモデル `supply_model` の読み込み)。
class SupplyContextReader extends TradeContextSource {
  SupplyContextReader(this._client);

  final GraphQLClient _client;

  @override
  Future<TradeContext> readOrder(String detailId) async {
    final d = await _client.query$SupplyOrderDetailContextPageRead(
      Options$Query$SupplyOrderDetailContextPageRead(
        variables: Variables$Query$SupplyOrderDetailContextPageRead(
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
    final h = await _client.query$SupplyOrderContextPageRead(
      Options$Query$SupplyOrderContextPageRead(
        variables: Variables$Query$SupplyOrderContextPageRead(
          first: 1,
          filter: Input$TransOrderFilter(
            transOrderId: Input$UUIDFilter(equalTo: detail.transOrderId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(h.exception);
    final stakeholder =
        h.parsedData?.allTransOrders?.nodes.firstOrNull?.stakeholderId;
    if (stakeholder == null) {
      throw TradeContextSource.missing(detail.transOrderId);
    }
    return TradeContext(
      headerId: detail.transOrderId,
      itemId: detail.itemId,
      stakeholderId: stakeholder,
    );
  }

  @override
  Future<TradeContext> readPurchase(String detailId) async {
    final d = await _client.query$SupplyPurchaseDetailContextPageRead(
      Options$Query$SupplyPurchaseDetailContextPageRead(
        variables: Variables$Query$SupplyPurchaseDetailContextPageRead(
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
    final h = await _client.query$SupplyPurchaseContextPageRead(
      Options$Query$SupplyPurchaseContextPageRead(
        variables: Variables$Query$SupplyPurchaseContextPageRead(
          first: 1,
          filter: Input$TransPurchaseFilter(
            transPurchaseId: Input$UUIDFilter(equalTo: detail.transPurchaseId),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(h.exception);
    final stakeholder =
        h.parsedData?.allTransPurchases?.nodes.firstOrNull?.stakeholderId;
    if (stakeholder == null) {
      throw TradeContextSource.missing(detail.transPurchaseId);
    }
    return TradeContext(
      headerId: detail.transPurchaseId,
      itemId: detail.itemId,
      stakeholderId: stakeholder,
    );
  }
}

/// 支給の登録(DB の関数 `supply_register`)。保存すると、1 回の呼び出しで伝票・明細が作られる。
///
/// 場面([SupplyScene])から、受け取り・相手先の所有・自社の所有の boolean を決めて送る(場面そのものは送らない)。
/// 「予定」の場面はロットを指定しないため、在庫は動かさない(ロットがつながっていなければ「予定」)。
/// ロットを指定する場面(顧客へ返す・返却不要・発注先から戻る・無償 → 有償の切り替え)は、選んだロット(`lot_id`)を送る。
/// 在庫を動かすか(顧客へ返す)・所有者だけを変えるか(返却不要・切り替え)は、DB の関数が boolean と異常の有無で決める。
///
/// パターン: Adapter(画面の入力と DB の関数の呼び出しを変換する)
class SupplyRegisterRepository extends AppendOnlyOperationRepository {
  SupplyRegisterRepository(
    super.definition,
    this.side,
    this._client,
    this._context,
  );

  final TradeSide side;
  final GraphQLClient _client;
  final SupplyContextReader _context;

  @override
  Future<EntityRecord> execute(EntityRecord record) async {
    final scene = SupplyScene.byLabel(record.valueOf('scene'));
    if (scene == null || scene.side != side) {
      throw const EntityValidationException({
        'scene': EntityFieldError.invalidChoice,
      });
    }
    // ロットの選択・起因の異常が要る場面は、選んでいなければ項目のエラー(DB へは送らない)
    final lot = record.valueOf('lot');
    final complaint = record.valueOf('complaint');
    final resourcePlan = record.valueOf('resource_plan');
    final container = record.valueOf('container');
    final missing = <String, EntityFieldError>{
      if (scene.needsLot && lot.isEmpty) 'lot': EntityFieldError.required,
      if (scene.needsComplaint && complaint.isEmpty)
        'complaint': EntityFieldError.required,
      if (scene.needsContainer && container.isEmpty)
        'container': EntityFieldError.required,
    };
    if (missing.isNotEmpty) throw EntityValidationException(missing);
    final detailId = record.valueOf('target').split(':').last;
    final ctx = await _context.read(side, detailId);
    final price = record.valueOf('unit_price');
    final date = record.valueOf('scheduled_at');
    final reason = record.valueOf('reason');
    final detail = <String, Object?>{
      'item_id': ctx.itemId,
      'quantity': record.valueOf('quantity'),
      if (price.isNotEmpty) 'unit_price': price,
      if (date.isNotEmpty) 'scheduled_at': '${date}T00:00:00',
      if (scene.needsLot) 'lot_id': lot,
      if (scene.needsContainer) 'container_id': container,
      if (resourcePlan.isNotEmpty) 'resource_plan_id': resourcePlan,
      switch (side) {
        TradeSide.order => 'order_detail_id',
        TradeSide.purchase => 'purchase_detail_id',
      }: detailId,
    };
    final r = await _client.mutate$SupplyRegisterPageCall(
      Options$Mutation$SupplyRegisterPageCall(
        variables: Variables$Mutation$SupplyRegisterPageCall(
          pStakeholderId: ctx.stakeholderId,
          pReceive: scene.receive,
          pCounterpartOwns: scene.counterpartOwns,
          pCompanyOwns: scene.companyOwns,
          pDetails: [detail],
          pOrderId: side == TradeSide.order ? ctx.headerId : null,
          pPurchaseId: side == TradeSide.purchase ? ctx.headerId : null,
          pComplaintId: scene.needsComplaint ? complaint : null,
          pReason: reason.isEmpty ? null : reason,
        ),
      ),
    );
    checkOperation(r.exception);
    final id = r.parsedData?.supplyRegister?.transSupply?.transSupplyId;
    if (id == null) {
      throw const OperationFailure('OPR01', '支給が登録されませんでした');
    }
    return EntityRecord(id: id, values: record.values);
  }
}

/// 支給で選ぶロットの取得元(読み取り専用。DB のビュー `v_visiter_valuation`)。
///
/// 選択画面(`EntityPickerDestination`)・参照の表示名に使う。品目・数量・仮止め・社外の所有・譲渡は DB の列(boolean)をそのまま写す。
/// 抽出条件・並び順は無視する(絞り込み(品目)と並べ替えはテーブル側)。
///
/// パターン: Adapter(ビューの行 → 画面の [EntityRecord])
class SupplyLotRepository implements IEntityRepository {
  SupplyLotRepository(this._client);

  final GraphQLClient _client;

  @override
  EntityDefinition get definition => supplyLotDefinition;

  Future<List<EntityRecord>> _read(
    int first,
    int offset, {
    String? id,
  }) async {
    final result = await _client.query$SupplyLotPageRead(
      Options$Query$SupplyLotPageRead(
        variables: Variables$Query$SupplyLotPageRead(
          first: first,
          offset: offset,
          filter: id == null
              ? null
              : Input$VVisiterValuationFilter(
                  transVisiterId: Input$UUIDFilter(equalTo: id),
                ),
          orderBy: [Enum$VVisiterValuationsOrderBy.SYMBOL_ASC],
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    checkOperation(result.exception);
    final nodes = result.parsedData?.allVVisiterValuations?.nodes ?? const [];
    return [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.transVisiterId,
            values: {
              'symbol': n.symbol ?? '',
              'item': n.itemId ?? '',
              'quantity': numberText(n.quantity),
              'held': n.held == true ? flagOn : '',
              'external_owned': n.externalOwned == true ? flagOn : '',
              'transferred': n.transferred == true ? flagOn : '',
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
