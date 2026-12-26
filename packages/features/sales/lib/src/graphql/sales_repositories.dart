import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;
import 'package:sales_model/sales_model.dart';

import '../entities/sales_definitions.dart';

/// 営業の実体の取得元(GraphQL 版)。アプリが [GraphQLClient] を渡して組み立て、
/// `entityRepositoryOverridesProvider` に渡すと、サンプル(メモリ上)の代わりに使われる。
///
/// 対象は、DB に対応する実体(受注・受注明細・出荷予定(出荷オーダー)・出荷指示(出荷オーダー明細))。
/// いずれも登録・更新・削除(論理削除)ができる。出荷予定の運送業者は、利害関係者のうち運送業者(`is_logistics`)。
/// 履歴ID+IDの参照(顧客・品目)は、画面の ID から最新の履歴ID を引いて送る。担当者(更新者)は送らない。
/// キャンセル・停止・残など、操作の DB 関数やビューで決まる項目は読み取り専用で、ここからは書かない。
///
/// 受注明細は、キャンセル数量・停止・顧客所有・残(DB のビュー `v_order_detail_balance`)を読み取り専用の項目で持つ。
/// 残・全部キャンセル済みは、DB のビューの列をそのまま使う(画面で計算しない)。
///
/// 生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(絞り込みと並べ替えはテーブル側。サンプルと同じ)。
///
/// パターン: Adapter(生成された読み込みの結果と、画面の [EntityRecord] を変換する)
List<IEntityRepository> salesRepositories(
  GraphQLClient client, {
  AuditUserSource? auditUser,
}) {
  final language = _LanguageCode(client);
  return [
    _OrderRepository(_orderDefinition, client, language, auditUser: auditUser),
    _OrderDetailRepository(
      _orderDetailDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _ShippingOrderRepository(
      _shippingOrderDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _ShippingOrderDetailRepository(
      _shippingOrderDetailDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
  ];
}

EntityDefinition _definition(String key) =>
    salesDefinitions.firstWhere((d) => d.key == key);

/// 書き込める定義。取得元が値を返す項目のうち、[readOnlyKeys] だけを読み取り専用にし、ほかは生成された定義のまま編集できる。
EntityDefinition _writableDefinition(
  String key,
  Set<String> supplied,
  Set<String> readOnlyKeys, [
  List<FieldDefinition> extraFields = const [],
]) {
  final d = _definition(key);
  return EntityDefinition(
    key: d.key,
    owner: d.owner,
    isTree: d.isTree,
    treeTitle: d.treeTitle,
    treeTags: d.treeTags,
    inlineInOwner: d.inlineInOwner,
    uniqueKeys: d.uniqueKeys,
    reverseLists: d.reverseLists,
    // 表の中の表(受注明細は受注の台帳に入る)・行の操作を落とすと、台帳が開けない
    nest: d.nest,
    viewOnly: d.viewOnly,
    rowActions: d.rowActions,
    inMenu: d.inMenu,
    compactFlags: d.compactFlags,
    confirmSave: d.confirmSave,
    dimWhen: d.dimWhen,
    fields: [
      for (final f in d.fields)
        if (supplied.contains(f.key))
          readOnlyKeys.contains(f.key) ? _readOnly(f) : f,
      ...extraFields,
    ],
  );
}

/// 受注: 顧客は `stakeholder_id`(利害関係者の ID)。
final EntityDefinition _orderDefinition = _writableDefinition('order', {
  'order_number',
  'customer_order_number',
  'stakeholder_id',
  'order_processing_date',
  'delivery_date',
  'deadline',
  'remarks',
}, const {});

/// 受注明細: キャンセル数量・停止・残・精算額は、DB のビューの列・操作の DB 関数で決まる(読み取り専用)。
final EntityDefinition _orderDetailDefinition = _writableDefinition(
  'orderdetail',
  {
    'item_id',
    'quantity',
    'unit_price',
    'price_adjustment',
    'fixed_price',
    'master_error_count',
    'delivery_date',
    'deadline',
    'customer_property',
    'remarks',
    'cancel_quantity',
    'stop',
    'remaining_quantity',
    'open_quantity',
    'cancel_closed',
    'settlement_amount',
  },
  const {
    'master_error_count',
    'cancel_quantity',
    'stop',
    'remaining_quantity',
    'open_quantity',
    'cancel_closed',
    'settlement_amount',
  },
);

/// 出荷予定(出荷オーダー)。運送業者は利害関係者(運送業者のフラグがオンの行)。
final EntityDefinition _shippingOrderDefinition = _writableDefinition(
  'shipplan',
  {'order', 'code', 'date', 'arrival', 'carrier', 'remarks'},
  const {},
);

/// 出荷指示(出荷オーダー明細)。品目・梱包サイズは、受注明細の品目から分かるため持たない。
final EntityDefinition _shippingOrderDetailDefinition = _writableDefinition(
  'shipline',
  {'orderdetail', 'qty', 'date', 'arrival', 'remarks'},
  const {},
  [
    // スキップの警告(前の工程に実績が無いまま進んでいる受注明細。値は DB のビュー v_order_detail_skip の symbol。空 = 警告なし)
    const FieldDefinition(key: 'skipwarn', kind: FieldKind.text, required: false, readOnly: true),
  ],
);

FieldDefinition _readOnly(FieldDefinition f) => FieldDefinition(
  key: f.key,
  kind: f.kind,
  required: false,
  readOnly: true,
  options: f.options,
  reference: f.reference,
);

/// 検証用 DB の言語コード `ja` の ID(読み込みの必須の条件)。最初の1回だけ引く。
class _LanguageCode {
  _LanguageCode(this._client);

  final GraphQLClient _client;
  Future<String>? _id;

  Future<String> get id => _id ??= _load();

  Future<String> _load() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(
          'query { allSharedLanguageCodes(first: 20, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ??
        const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == 'ja') {
        return n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード ja が見つかりません');
  }
}

abstract class _ReadOnlyRepository implements IEntityRepository {
  _ReadOnlyRepository(
    this.definition,
    this.client,
    this.language, {
    this.auditUser,
  });

  /// 最新の履歴ID(マスタの履歴の `revision` が最大の行)。マスタの ID から引く。
  Future<String> latestHistoryId(
    String query,
    String listKey,
    String masterId,
  ) async {
    final result = await client.query(
      QueryOptions(
        document: gql(query),
        variables: {'id': masterId},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?[listKey] as Map?)?['nodes'] as List? ?? const [];
    if (nodes.isEmpty) throw StateError('履歴が見つかりません: $masterId');
    return (nodes.first as Map)['historyId'] as String;
  }

  Future<String> stakeholderHistoryId(String id) => latestHistoryId(
    'query(\$id: UUID!) { allHistoryMstrStakeholders(first: 1, condition: {mstrStakeholderId: \$id}, orderBy: REVISION_DESC) { nodes { historyId } } }',
    'allHistoryMstrStakeholders',
    id,
  );

  Future<String> itemHistoryId(String id) => latestHistoryId(
    'query(\$id: UUID!) { allHistoryMstrItems(first: 1, condition: {mstrItemId: \$id}, orderBy: REVISION_DESC) { nodes { historyId } } }',
    'allHistoryMstrItems',
    id,
  );

  /// 画面の値(文字)を、送る値にする。空は null。
  static String? str(EntityRecord r, String key) {
    final v = r.valueOf(key).trim();
    return v.isEmpty ? null : v;
  }

  /// 日付(年-月-日)を、送る日時(ISO 8601)にする。
  static String? isoDate(EntityRecord r, String key) {
    final v = str(r, key);
    if (v == null) return null;
    final d = DateTime.tryParse(v);
    return d?.toIso8601String();
  }

  static bool? yes(EntityRecord r, String key) {
    final v = str(r, key);
    return v == null ? null : v == 'はい';
  }

  /// 必須の項目が空・数値・日付が不正なときは [EntityValidationException]。
  void validate(EntityRecord r) {
    final errors = <String, EntityFieldError>{};
    for (final f in definition.fields) {
      if (f.readOnly) continue;
      final v = r.valueOf(f.key).trim();
      if (v.isEmpty) {
        if (f.required) errors[f.key] = EntityFieldError.required;
        continue;
      }
      if (f.kind == FieldKind.number && num.tryParse(v) == null) {
        errors[f.key] = EntityFieldError.invalidNumber;
      }
      if (f.kind == FieldKind.date && DateTime.tryParse(v) == null) {
        errors[f.key] = EntityFieldError.invalidDate;
      }
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);
  }

  @override
  final EntityDefinition definition;
  final GraphQLClient client;
  final _LanguageCode language;

  /// 更新者(ログイン中の担当者)を返す関数。無いとき・ログインしていないときは、更新者を送らない。
  final AuditUserSource? auditUser;

  /// 書き込みのたびに、更新者を引く(ログインしていなければ null)。
  Future<AuditUser?> updater() async => auditUser == null ? null : auditUser!();

  @override
  Future<EntityRecord> save(EntityRecord record) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 読み取り専用です');

  static String text(Object? v) => v == null ? '' : '$v';

  /// 日付(ISO 8601)を、画面の日付の形(年-月-日)にする。
  static String date(Object? v) {
    final s = text(v);
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  /// DB の numeric(文字列)を、画面の数値の形にする(小数の 0 は省く)。
  static String number(Object? v) {
    final s = text(v);
    if (s.isEmpty) return '';
    final n = num.tryParse(s);
    if (n == null) return s;
    return n == n.roundToDouble() ? '${n.round()}' : '$n';
  }

  static String flag(bool? v) => v == true ? flagOn : '';

  /// 画面の選択(はい/いいえ)の値。
  static String yesNo(bool? v) => v == null ? '' : (v ? 'はい' : 'いいえ');
}

class _OrderRepository
    extends _ReadOnlyRepository
    implements IQueryableEntityRepository {
  _OrderRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(
    Query$OrderPageRead$allTransOrders$nodes n,
  ) => EntityRecord(
    id: n.transOrderId,
    values: {
      ...entityUpdaterValue(n),
      'order_number': _ReadOnlyRepository.text(n.orderNumber),
      'customer_order_number': _ReadOnlyRepository.text(n.customerOrderNumber),
      'stakeholder_id': _ReadOnlyRepository.text(n.stakeholderId),
      'order_processing_date': _ReadOnlyRepository.date(n.orderProcessingDate),
      'delivery_date': _ReadOnlyRepository.date(n.deliveryDate),
      'deadline': _ReadOnlyRepository.date(n.deadline),
      'remarks': _ReadOnlyRepository.text(n.remarks),
    },
  );

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$OrderPageRead(
      Options$Query$OrderPageRead(
        variables: Variables$Query$OrderPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransOrders?.nodes ??
              const <Query$OrderPageRead$allTransOrders$nodes?>[])
        if (n != null) _record(n),
    ];
  }

  /// DB のページ分け・並べ替え・絞り込み(件数つき)。
  Future<EntityPage> _page(
    int first,
    int offset, {
    Input$TransOrderFilter? filter,
    List<Enum$TransOrdersOrderBy>? orderBy,
  }) async {
    final result = await client.query$OrderPageRead(
      Options$Query$OrderPageRead(
        variables: Variables$Query$OrderPageRead(
          first: first,
          offset: offset,
          filter: filter == null || filter.toJson().isEmpty ? null : filter,
          orderBy: orderBy ?? _defaultOrder,
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final connection = result.parsedData?.allTransOrders;
    final records = [
      for (final n in connection?.nodes ?? const [])
        if (n != null) _record(n),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$TransOrdersOrderBy.ORDER_PROCESSING_DATE_DESC,
    Enum$TransOrdersOrderBy.TRANS_ORDER_ID_ASC,
  ];

  /// 列(項目のキー)の並べ替え。DB の列でないもの(顧客の名称など)は既定のまま。
  static List<Enum$TransOrdersOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'order_number' => asc ? Enum$TransOrdersOrderBy.ORDER_NUMBER_ASC : Enum$TransOrdersOrderBy.ORDER_NUMBER_DESC,
      'customer_order_number' => asc ? Enum$TransOrdersOrderBy.CUSTOMER_ORDER_NUMBER_ASC : Enum$TransOrdersOrderBy.CUSTOMER_ORDER_NUMBER_DESC,
      'order_processing_date' => asc ? Enum$TransOrdersOrderBy.ORDER_PROCESSING_DATE_ASC : Enum$TransOrdersOrderBy.ORDER_PROCESSING_DATE_DESC,
      'delivery_date' => asc ? Enum$TransOrdersOrderBy.DELIVERY_DATE_ASC : Enum$TransOrdersOrderBy.DELIVERY_DATE_DESC,
      'deadline' => asc ? Enum$TransOrdersOrderBy.DEADLINE_ASC : Enum$TransOrdersOrderBy.DEADLINE_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$TransOrdersOrderBy.TRANS_ORDER_ID_ASC];
  }

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async => (await query(EntityQuery(filter: filter, take: take))).records;

  /// 検索窓の文字(受注番号・客先の受注番号・シンボルの部分一致)・列の並べ替え・id の絞り込み(`ids`。表の中の表が、子の検索で見つかった親を引く)を DB へ渡す。
  /// 絞り込みの項目(`filter`)は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    final word = query.keyword.trim();
    final page = await _page(
      query.take,
      query.skip,
      filter: Input$TransOrderFilter(
        transOrderId: query.ids.isEmpty
            ? null
            : Input$UUIDFilter($in: query.ids.toList()),
        or: word.isEmpty
            ? null
            : [
                Input$TransOrderFilter(orderNumber: Input$StringFilter(includesInsensitive: word)),
                Input$TransOrderFilter(customerOrderNumber: Input$StringFilter(includesInsensitive: word)),
                Input$TransOrderFilter(symbol: Input$StringFilter(includesInsensitive: word)),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    if (query.filter.isEmpty) return page;
    return EntityPage([
      for (final r in page.records)
        if (query.filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transOrderId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final customerId = _ReadOnlyRepository.str(record, 'stakeholder_id');
    final vars = <String, dynamic>{
      'orderNumber': _ReadOnlyRepository.str(record, 'order_number'),
      'customerOrderNumber': _ReadOnlyRepository.str(
        record,
        'customer_order_number',
      ),
      'stakeholderHistoryId': customerId == null
          ? null
          : await stakeholderHistoryId(customerId),
      'stakeholderId': customerId,
      'orderProcessingDate': _ReadOnlyRepository.isoDate(
        record,
        'order_processing_date',
      ),
      'deliveryDate': _ReadOnlyRepository.isoDate(record, 'delivery_date'),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final result = await client.mutate$OrderPageCreate(
        Options$Mutation$OrderPageCreate(
          variables: Variables$Mutation$OrderPageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result.parsedData!.createTransOrder!.transOrder!.transOrderId;
    } else {
      final result = await client.mutate$OrderPageEdit(
        Options$Mutation$OrderPageEdit(
          variables: Variables$Mutation$OrderPageEdit.fromJson({
            ...vars,
            'transOrderId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$OrderPageRemove(
      Options$Mutation$OrderPageRemove(
        variables: Variables$Mutation$OrderPageRemove(
          transOrderId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}

class _OrderDetailRepository
    extends _ReadOnlyRepository
    implements IQueryableEntityRepository {
  _OrderDetailRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(dynamic n) {
    final b = n.balance;
    final a = n.amount;
    return EntityRecord(
      id: n.transOrderDetailId,
      parentId: n.transOrderId,
      values: {
        ...entityUpdaterValue(n),
        // 定義に項目は無いが、他の実体から選ぶときの表示(番号)に使う
        'symbol': _ReadOnlyRepository.text(n.symbol),
        'item_id': _ReadOnlyRepository.text(n.itemId),
        'quantity': _ReadOnlyRepository.number(n.quantity),
        'unit_price': _ReadOnlyRepository.number(n.unitPrice),
        'price_adjustment': _ReadOnlyRepository.number(n.priceAdjustment),
        'fixed_price': _ReadOnlyRepository.number(n.fixedPrice),
        'master_error_count': _ReadOnlyRepository.text(n.masterErrorCount),
        'delivery_date': _ReadOnlyRepository.date(n.deliveryDate),
        'deadline': _ReadOnlyRepository.date(n.deadline),
        'remarks': _ReadOnlyRepository.text(n.remarks),
        'cancel_quantity': _ReadOnlyRepository.number(n.cancelQuantity),
        'stop': _ReadOnlyRepository.flag(n.stop),
        'customer_property': _ReadOnlyRepository.yesNo(n.customerProperty),
        // 残・全部キャンセル済みは、DB のビュー(v_order_detail_balance)の列。画面で計算しない
        'remaining_quantity': _ReadOnlyRepository.number(b?.remainingQuantity),
        'open_quantity': _ReadOnlyRepository.number(b?.openQuantity),
        'cancel_closed': _ReadOnlyRepository.flag(b?.cancelClosed),
        'settlement_amount': _ReadOnlyRepository.number(b?.settlementAmount),
        // 取引の通貨(顧客の履歴の通貨)の記号と、基準通貨の金額(最新のレートでの目安)・レートが仮か。DB のビュー(v_order_detail_amount)の値
        'currency_symbol': _ReadOnlyRepository.text(a?.currencySymbol),
        'amount_base': _ReadOnlyRepository.number(a?.amountBase),
        'rate_provisional': _ReadOnlyRepository.flag(a?.provisional),
      },
    );
  }

  Future<List<EntityRecord>> _read(
    String orderId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$OrderDetailPageRead(
      Options$Query$OrderDetailPageRead(
        variables: Variables$Query$OrderDetailPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transOrderId': orderId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransOrderDetails?.nodes ??
              const <Query$OrderDetailPageRead$allTransOrderDetails$nodes?>[])
        if (n != null) _record(n),
    ];
  }

  /// 親を問わない台帳の読み込み(DB のページ分け・並べ替え・絞り込み。親ごとに読まない)。
  Future<EntityPage> _ledger(
    int first,
    int offset, {
    Input$TransOrderDetailFilter? filter,
    List<Enum$TransOrderDetailsOrderBy>? orderBy,
  }) async {
    final result = await client.query$OrderDetailLedgerPageRead(
      Options$Query$OrderDetailLedgerPageRead(
        variables: Variables$Query$OrderDetailLedgerPageRead(
          first: first,
          offset: offset,
          filter: filter == null || filter.toJson().isEmpty ? null : filter,
          orderBy: orderBy ?? _defaultOrder,
          languageCodeId: await language.id,
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final connection = result.parsedData?.allTransOrderDetails;
    final records = [
      for (final n in connection?.nodes ?? const [])
        if (n != null) _record(n),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$TransOrderDetailsOrderBy.SYMBOL_ASC,
    Enum$TransOrderDetailsOrderBy.TRANS_ORDER_DETAIL_ID_ASC,
  ];

  /// 列(項目のキー)の並べ替え。DB の列でないもの(残・通貨など)は既定のまま。
  static List<Enum$TransOrderDetailsOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'symbol' => asc ? Enum$TransOrderDetailsOrderBy.SYMBOL_ASC : Enum$TransOrderDetailsOrderBy.SYMBOL_DESC,
      'quantity' => asc ? Enum$TransOrderDetailsOrderBy.QUANTITY_ASC : Enum$TransOrderDetailsOrderBy.QUANTITY_DESC,
      'unit_price' => asc ? Enum$TransOrderDetailsOrderBy.UNIT_PRICE_ASC : Enum$TransOrderDetailsOrderBy.UNIT_PRICE_DESC,
      'delivery_date' => asc ? Enum$TransOrderDetailsOrderBy.DELIVERY_DATE_ASC : Enum$TransOrderDetailsOrderBy.DELIVERY_DATE_DESC,
      'deadline' => asc ? Enum$TransOrderDetailsOrderBy.DEADLINE_ASC : Enum$TransOrderDetailsOrderBy.DEADLINE_DESC,
      'cancel_quantity' => asc ? Enum$TransOrderDetailsOrderBy.CANCEL_QUANTITY_ASC : Enum$TransOrderDetailsOrderBy.CANCEL_QUANTITY_DESC,
      'stop' => asc ? Enum$TransOrderDetailsOrderBy.STOP_ASC : Enum$TransOrderDetailsOrderBy.STOP_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$TransOrderDetailsOrderBy.TRANS_ORDER_DETAIL_ID_ASC];
  }

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async => (await query(EntityQuery(filter: filter, take: take))).records;

  /// 品目(`item_id`)・親(`order`)の絞り込みと、検索窓の文字(シンボル・品目コード・品目の名称と読み)・列の並べ替えを DB へ渡す。
  /// ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    String? id(String key) {
      final v = query.filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final item = id('item_id');
    final parent = id('order');
    final word = query.keyword.trim();
    final page = await _ledger(
      query.take,
      query.skip,
      filter: Input$TransOrderDetailFilter(
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        transOrderId: query.parentIds.isNotEmpty
            ? Input$UUIDFilter($in: query.parentIds.toList())
            : parent == null
            ? null
            : Input$UUIDFilter(equalTo: parent),
        transOrderDetailId: query.ids.isEmpty
            ? null
            : Input$UUIDFilter($in: query.ids.toList()),
        or: word.isEmpty
            ? null
            : [
                Input$TransOrderDetailFilter(
                  symbol: Input$StringFilter(includesInsensitive: word),
                ),
                Input$TransOrderDetailFilter(
                  vOrderDetailBalanceByTransOrderDetailId: Input$VOrderDetailBalanceFilter(
                    itemSearchText: Input$StringFilter(includesInsensitive: word),
                  ),
                ),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where(
      (e) => e.key != 'item_id' && e.key != 'order',
    );
    return EntityPage([
      for (final r in page.records)
        if (rest.every((e) => r.valueOf(e.key) == e.value)) r,
    ], total: page.total);
  }

  /// 親を決めない一覧(参照の選択肢・表の中の表)。親ごとに読まず、DB の台帳のビューから 1 回で読む(明細の件数が親ごとの上限に切られない)。
  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => (await _ledger(take, skip)).records;

  @override
  Future<EntityRecord?> findById(String id) async {
    // 受注明細は受注の下でしか引けない(読み込みが受注を必須にしている)ため、明細の ID から受注を引く
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transOrderDetailByTransOrderDetailId(transOrderDetailId: \$id) { transOrderId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final orderId =
        (result.data?['transOrderDetailByTransOrderDetailId']
                as Map?)?['transOrderId']
            as String?;
    if (orderId == null) return null;
    final rows = await _read(orderId, 1, 0, {
      'transOrderDetailId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async =>
      parentId == null ? const [] : _read(parentId, 200, 0, const {});

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final itemId = _ReadOnlyRepository.str(record, 'item_id')!;
    final vars = <String, dynamic>{
      'itemHistoryId': await itemHistoryId(itemId),
      'itemId': itemId,
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'unitPrice': _ReadOnlyRepository.str(record, 'unit_price') ?? '0',
      'priceAdjustment': _ReadOnlyRepository.str(record, 'price_adjustment'),
      'fixedPrice': _ReadOnlyRepository.str(record, 'fixed_price'),
      'deliveryDate': _ReadOnlyRepository.isoDate(record, 'delivery_date'),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'customerProperty': _ReadOnlyRepository.yes(record, 'customer_property'),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final parentId = record.parentId;
      if (parentId == null) {
        throw const EntityValidationException({
          EntityValidationException.parentKey: EntityFieldError.required,
        });
      }
      final result = await client.mutate$OrderDetailPageCreate(
        Options$Mutation$OrderDetailPageCreate(
          variables: Variables$Mutation$OrderDetailPageCreate.fromJson({
            ...vars,
            'transOrderId': parentId,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransOrderDetail!
          .transOrderDetail!
          .transOrderDetailId;
    } else {
      final result = await client.mutate$OrderDetailPageEdit(
        Options$Mutation$OrderDetailPageEdit(
          variables: Variables$Mutation$OrderDetailPageEdit.fromJson({
            ...vars,
            'transOrderDetailId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$OrderDetailPageRemove(
      Options$Mutation$OrderDetailPageRemove(
        variables: Variables$Mutation$OrderDetailPageRemove(
          transOrderDetailId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}

class _ShippingOrderRepository extends _ReadOnlyRepository {
  _ShippingOrderRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(
    Query$ShippingOrderPageRead$allTransShippingOrders$nodes n,
  ) => EntityRecord(
    id: n.transShippingOrderId,
    values: {
      ...entityUpdaterValue(n),
      'order': _ReadOnlyRepository.text(n.transOrderId),
      'code': _ReadOnlyRepository.text(n.code),
      'date': _ReadOnlyRepository.date(n.estimatedShippingDate),
      'arrival': _ReadOnlyRepository.date(n.estimatedArrivalDate),
      'carrier': _ReadOnlyRepository.text(n.stakeholderId),
      'remarks': _ReadOnlyRepository.text(n.remarks),
    },
  );

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$ShippingOrderPageRead(
      Options$Query$ShippingOrderPageRead(
        variables: Variables$Query$ShippingOrderPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransShippingOrders?.nodes ??
              const <
                Query$ShippingOrderPageRead$allTransShippingOrders$nodes?
              >[])
        if (n != null) _record(n),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transShippingOrderId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final carrierId = _ReadOnlyRepository.str(record, 'carrier');
    final vars = <String, dynamic>{
      'transOrderId': _ReadOnlyRepository.str(record, 'order'),
      'estimatedShippingDate': _ReadOnlyRepository.isoDate(record, 'date'),
      'code': _ReadOnlyRepository.str(record, 'code'),
      'estimatedArrivalDate': _ReadOnlyRepository.str(record, 'arrival'),
      'stakeholderHistoryId': carrierId == null
          ? null
          : await stakeholderHistoryId(carrierId),
      'stakeholderId': carrierId,
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final result = await client.mutate$ShippingOrderPageCreate(
        Options$Mutation$ShippingOrderPageCreate(
          variables: Variables$Mutation$ShippingOrderPageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransShippingOrder!
          .transShippingOrder!
          .transShippingOrderId;
    } else {
      final result = await client.mutate$ShippingOrderPageEdit(
        Options$Mutation$ShippingOrderPageEdit(
          variables: Variables$Mutation$ShippingOrderPageEdit.fromJson({
            ...vars,
            'transShippingOrderId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$ShippingOrderPageRemove(
      Options$Mutation$ShippingOrderPageRemove(
        variables: Variables$Mutation$ShippingOrderPageRemove(
          transShippingOrderId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}

class _ShippingOrderDetailRepository extends _ReadOnlyRepository {
  _ShippingOrderDetailRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(
    Query$ShippingOrderDetailPageRead$allTransShippingOrderDetails$nodes n,
  ) => EntityRecord(
    id: n.transShippingOrderDetailId,
    parentId: n.transShippingOrderId,
    values: {
      ...entityUpdaterValue(n),
      'orderdetail': _ReadOnlyRepository.text(n.transOrderDetailId),
      'qty': _ReadOnlyRepository.number(n.shippingQuantity),
      'date': _ReadOnlyRepository.date(n.estimatedShippingDate),
      'arrival': _ReadOnlyRepository.date(n.estimatedArrivalDate),
      'skipwarn': _ReadOnlyRepository.text(
        n.order_detail?.skip?.hasSkip == true ? n.order_detail?.skip?.skippedSymbols : null,
      ),
      'remarks': _ReadOnlyRepository.text(n.remarks),
    },
  );

  Future<List<EntityRecord>> _read(
    String shippingOrderId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$ShippingOrderDetailPageRead(
      Options$Query$ShippingOrderDetailPageRead(
        variables: Variables$Query$ShippingOrderDetailPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transShippingOrderId': shippingOrderId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransShippingOrderDetails?.nodes ??
              const <
                Query$ShippingOrderDetailPageRead$allTransShippingOrderDetails$nodes?
              >[])
        if (n != null) _record(n),
    ];
  }

  /// 親(出荷予定)が決まらない一覧は、出荷予定ごとに引く(台帳の「表の中の表」は、親ごとに [findByParent] を使う)。
  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];

  @override
  Future<EntityRecord?> findById(String id) async {
    // 出荷指示は出荷予定の下でしか引けない(読み込みが出荷予定を必須にしている)ため、明細の ID から親を引く
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transShippingOrderDetailByTransShippingOrderDetailId(transShippingOrderDetailId: \$id) { transShippingOrderId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final parentId =
        (result.data?['transShippingOrderDetailByTransShippingOrderDetailId']
                as Map?)?['transShippingOrderId']
            as String?;
    if (parentId == null) return null;
    final rows = await _read(parentId, 1, 0, {
      'transShippingOrderDetailId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async =>
      parentId == null ? const [] : _read(parentId, 200, 0, const {});

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final vars = <String, dynamic>{
      'transOrderDetailId': _ReadOnlyRepository.str(record, 'orderdetail'),
      'estimatedShippingDate': _ReadOnlyRepository.isoDate(record, 'date'),
      'estimatedArrivalDate': _ReadOnlyRepository.str(record, 'arrival'),
      'shippingQuantity': _ReadOnlyRepository.str(record, 'qty'),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final parentId = record.parentId;
      if (parentId == null) {
        throw const EntityValidationException({
          EntityValidationException.parentKey: EntityFieldError.required,
        });
      }
      final result = await client.mutate$ShippingOrderDetailPageCreate(
        Options$Mutation$ShippingOrderDetailPageCreate(
          variables: Variables$Mutation$ShippingOrderDetailPageCreate.fromJson({
            ...vars,
            'transShippingOrderId': parentId,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransShippingOrderDetail!
          .transShippingOrderDetail!
          .transShippingOrderDetailId;
    } else {
      final result = await client.mutate$ShippingOrderDetailPageEdit(
        Options$Mutation$ShippingOrderDetailPageEdit(
          variables: Variables$Mutation$ShippingOrderDetailPageEdit.fromJson({
            ...vars,
            'transShippingOrderDetailId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(`remove = true`)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$ShippingOrderDetailPageRemove(
      Options$Mutation$ShippingOrderDetailPageRemove(
        variables: Variables$Mutation$ShippingOrderDetailPageRemove(
          transShippingOrderDetailId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}
