import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;
import 'package:purchasing_model/purchasing_model.dart';

import '../entities/purchasing_definitions.dart';

/// 購買の実体の取得元(GraphQL 版)。アプリが [GraphQLClient] を渡して組み立て、
/// `entityRepositoryOverridesProvider` に渡すと、サンプル(メモリ上)の代わりに使われる。
///
/// 対象は、DB に対応する実体(発注・発注明細)。発注明細は、キャンセル数量・停止・受入済み・残
/// (DB のビュー `v_purchase_detail_balance`)を読み取り専用の項目で持つ。残・全部キャンセル済みは、
/// DB のビューの列をそのまま使う(画面で計算しない)。発注数量を書き換えてキャンセルしない。
///
/// 発注・発注明細は登録・更新・削除(論理削除)ができる。仕入先・品目の履歴ID+IDは、画面の ID から最新の履歴ID を引いて送る。
/// 担当者(更新者)は送らない。キャンセル・停止・受入済み・残など、操作の DB 関数やビューで決まる項目は読み取り専用。発注の金額(purchase_amount・received_amount)は
/// 別のビュー(v_purchase_amount)の集計で、この読み込みには無いため、項目から外す。
/// 生成された型は、この中だけで使い、外へ出さない。抽出条件・並び順は無視する(サンプルと同じ)。
///
/// パターン: Adapter(生成された読み込みの結果と、画面の [EntityRecord] を変換する)
List<IEntityRepository> purchasingRepositories(
  GraphQLClient client, {
  AuditUserSource? auditUser,
}) {
  final language = _LanguageCode(client);
  return [
    _PurchaseRepository(
      _purchaseDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseDetailRepository(
      _purchaseDetailDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _UnrecRepository(_unrecDefinition, client, language, auditUser: auditUser),
    _UnrecDetailRepository(
      _unrecDetailDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseUnreservedRepository(
      purchasingDefinitions.firstWhere((d) => d.key == 'purchaseunreserved'),
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseRecRepository(
      _purchaseRecDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseLineRepository(
      _definition('purchaseline'),
      client,
      language,
      auditUser: auditUser,
    ),
    _PurchaseCertRepository(
      _purchaseCertDefinition,
      client,
      language,
      auditUser: auditUser,
    ),
  ];
}

EntityDefinition _definition(String key) =>
    purchasingDefinitions.firstWhere((d) => d.key == key);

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
    // 表の中の表・行の操作を落とすと、台帳が開けない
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

/// 発注: 取得元が値を返す項目。発注先は `stakeholder_id`(利害関係者の ID)。発注の金額は別のビュー(v_purchase_amount)の集計で、この読み込みには無い。
final EntityDefinition _purchaseDefinition = _writableDefinition(
  'purchase',
  {
    'symbol',
    'stakeholder_id',
    'register_at',
    'purchase_order_date',
    'deadline',
    'remarks',
  },
  const {'symbol'},
);

/// 発注明細: キャンセル数量・停止・受入済み・残は、DB のビューの列・操作の DB 関数で決まる(読み取り専用)。
final EntityDefinition _purchaseDetailDefinition = _writableDefinition(
  'purdetail',
  {
    'symbol',
    'trans_resource_plan_id',
    'item_id',
    'restocking_purchase',
    'quantity',
    'unit_price',
    'price_adjustment',
    'fixed_price',
    'material_supply',
    'paid_supply',
    'period',
    'remarks',
    'cancel_quantity',
    'stop',
    'received_quantity',
    'remaining_quantity',
    'open_quantity',
    'cancel_closed',
  },
  const {
    'symbol',
    'cancel_quantity',
    'stop',
    'received_quantity',
    'remaining_quantity',
    'open_quantity',
    'cancel_closed',
  },
);

/// 非計上: 非計上番号は DB の symbol(読み取り専用)。
final EntityDefinition _unrecDefinition = _writableDefinition(
  'unrec',
  {
    'symbol',
    'decision_date',
    'deadline',
    'expected_completion_date',
    'planned_shipping_date',
    'remarks',
  },
  const {'symbol'},
);

/// 非計上明細。
final EntityDefinition _unrecDetailDefinition =
    _writableDefinition('unrecdetail', {
      'item_id',
      'quantity',
      'unit_price',
      'price_adjustment',
      'fixed_price',
      'material_supply',
      'paid_supply',
      'deadline',
      'remarks',
    }, const {});

/// 発注品目成績書(受入実績に結び付いた成績書)。
final EntityDefinition _purchaseCertDefinition = _writableDefinition(
  'purcert',
  {'trans_certificate_id', 'remarks'},
  const {},
);

/// 受入実績: どの発注の受入かは、発注番号(発注明細の親の発注の symbol。読み取り専用)で示す。
final EntityDefinition _purchaseRecDefinition = _writableDefinition(
  'purchaserec',
  {
    'purchase_symbol',
    'trans_purchase_detail_id',
    'receive_at',
    'quantity',
    'remarks',
  },
  const {'purchase_symbol'},
  [
    // スキップの警告(外注の工程で、前の工程に実績が無いまま受け入れている。値は DB のビュー v_work_plan_skip の symbol。空 = 警告なし)
    const FieldDefinition(key: 'skipwarn', kind: FieldKind.text, required: false, readOnly: true, inEdit: false),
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
    return DateTime.tryParse(v)?.toIso8601String();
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

class _PurchaseRepository
    extends _ReadOnlyRepository
    implements IQueryableEntityRepository {
  _PurchaseRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(Query$PurchasePageRead$allTransPurchases$nodes n) =>
      EntityRecord(
        id: n.transPurchaseId,
        values: {
          ...entityUpdaterValue(n),
          'symbol': _ReadOnlyRepository.text(n.symbol),
          'stakeholder_id': _ReadOnlyRepository.text(n.stakeholderId),
          'register_at': _ReadOnlyRepository.date(n.registerAt),
          'purchase_order_date': _ReadOnlyRepository.date(n.purchaseOrderDate),
          'deadline': _ReadOnlyRepository.date(n.deadline),
          'remarks': _ReadOnlyRepository.text(n.remarks),
        },
      );

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchasePageRead(
      Options$Query$PurchasePageRead(
        variables: Variables$Query$PurchasePageRead.fromJson({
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
          in result.parsedData?.allTransPurchases?.nodes ??
              const <Query$PurchasePageRead$allTransPurchases$nodes?>[])
        if (n != null) _record(n),
    ];
  }

  /// DB のページ分け・並べ替え・絞り込み(件数つき)。
  Future<EntityPage> _page(
    int first,
    int offset, {
    Input$TransPurchaseFilter? filter,
    List<Enum$TransPurchasesOrderBy>? orderBy,
  }) async {
    final result = await client.query$PurchasePageRead(
      Options$Query$PurchasePageRead(
        variables: Variables$Query$PurchasePageRead(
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
    final connection = result.parsedData?.allTransPurchases;
    final records = [
      for (final n in connection?.nodes ?? const [])
        if (n != null) _record(n),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$TransPurchasesOrderBy.REGISTER_AT_DESC,
    Enum$TransPurchasesOrderBy.TRANS_PURCHASE_ID_ASC,
  ];

  /// 列(項目のキー)の並べ替え。DB の列でないもの(顧客の名称など)は既定のまま。
  static List<Enum$TransPurchasesOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'symbol' => asc ? Enum$TransPurchasesOrderBy.SYMBOL_ASC : Enum$TransPurchasesOrderBy.SYMBOL_DESC,
      'register_at' => asc ? Enum$TransPurchasesOrderBy.REGISTER_AT_ASC : Enum$TransPurchasesOrderBy.REGISTER_AT_DESC,
      'purchase_order_date' => asc ? Enum$TransPurchasesOrderBy.PURCHASE_ORDER_DATE_ASC : Enum$TransPurchasesOrderBy.PURCHASE_ORDER_DATE_DESC,
      'deadline' => asc ? Enum$TransPurchasesOrderBy.DEADLINE_ASC : Enum$TransPurchasesOrderBy.DEADLINE_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$TransPurchasesOrderBy.TRANS_PURCHASE_ID_ASC];
  }

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async => (await query(EntityQuery(filter: filter, take: take))).records;

  /// 検索窓の文字(シンボルの部分一致)・列の並べ替え・id の絞り込み(`ids`。表の中の表が、子の検索で見つかった親を引く)を DB へ渡す。
  /// 絞り込みの項目(`filter`)は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    final word = query.keyword.trim();
    final page = await _page(
      query.take,
      query.skip,
      filter: Input$TransPurchaseFilter(
        transPurchaseId: query.ids.isEmpty
            ? null
            : Input$UUIDFilter($in: query.ids.toList()),
        or: word.isEmpty
            ? null
            : [
                Input$TransPurchaseFilter(symbol: Input$StringFilter(includesInsensitive: word)),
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
      'transPurchaseId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final supplierId = _ReadOnlyRepository.str(record, 'stakeholder_id')!;
    final vars = <String, dynamic>{
      'stakeholderHistoryId': await stakeholderHistoryId(supplierId),
      'stakeholderId': supplierId,
      'registerAt': _ReadOnlyRepository.isoDate(record, 'register_at'),
      'purchaseOrderDate': _ReadOnlyRepository.isoDate(
        record,
        'purchase_order_date',
      ),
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
      final result = await client.mutate$PurchasePageCreate(
        Options$Mutation$PurchasePageCreate(
          variables: Variables$Mutation$PurchasePageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransPurchase!
          .transPurchase!
          .transPurchaseId;
    } else {
      final result = await client.mutate$PurchasePageEdit(
        Options$Mutation$PurchasePageEdit(
          variables: Variables$Mutation$PurchasePageEdit.fromJson({
            ...vars,
            'transPurchaseId': record.id,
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
    final result = await client.mutate$PurchasePageRemove(
      Options$Mutation$PurchasePageRemove(
        variables: Variables$Mutation$PurchasePageRemove(
          transPurchaseId: id,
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

class _PurchaseDetailRepository
    extends _ReadOnlyRepository
    implements IQueryableEntityRepository {
  _PurchaseDetailRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  EntityRecord _record(dynamic n) {
    final b = n.balance;
    final a = n.amount;
    final restocking = n.restockingPurchase;
    return EntityRecord(
      id: n.transPurchaseDetailId,
      parentId: n.transPurchaseId,
      values: {
        ...entityUpdaterValue(n),
        'symbol': _ReadOnlyRepository.text(n.symbol),
        'trans_resource_plan_id': _ReadOnlyRepository.text(
          n.transResourcePlanId,
        ),
        'item_id': _ReadOnlyRepository.text(n.itemId),
        'restocking_purchase': restocking == null
            ? ''
            : (restocking ? 'はい' : 'いいえ'),
        'quantity': _ReadOnlyRepository.number(n.quantity),
        'unit_price': _ReadOnlyRepository.number(n.unitPrice),
        'price_adjustment': _ReadOnlyRepository.number(n.priceAdjustment),
        'fixed_price': _ReadOnlyRepository.number(n.fixedPrice),
        'period': _ReadOnlyRepository.date(n.period),
        'material_supply': _ReadOnlyRepository.yesNo(n.materialSupply),
        'paid_supply': _ReadOnlyRepository.yesNo(n.paidSupply),
        'remarks': _ReadOnlyRepository.text(n.remarks),
        'cancel_quantity': _ReadOnlyRepository.number(n.cancelQuantity),
        'stop': _ReadOnlyRepository.flag(n.stop),
        // 残・全部キャンセル済みは、DB のビュー(v_purchase_detail_balance)の列。画面で計算しない
        'received_quantity': _ReadOnlyRepository.number(b?.receivedQuantity),
        'remaining_quantity': _ReadOnlyRepository.number(b?.remainingQuantity),
        'open_quantity': _ReadOnlyRepository.number(b?.openQuantity),
        'cancel_closed': _ReadOnlyRepository.flag(b?.cancelClosed),
        // 取引の通貨(仕入先の履歴の通貨)の記号と、基準通貨の金額(最新のレートでの目安)・レートが仮か。DB のビュー(v_purchase_detail_amount)の値
        'currency_symbol': _ReadOnlyRepository.text(a?.currencySymbol),
        'amount_base': _ReadOnlyRepository.number(a?.amountBase),
        'rate_provisional': _ReadOnlyRepository.flag(a?.provisional),
      },
    );
  }

  Future<List<EntityRecord>> _read(
    String purchaseId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchaseDetailPageRead(
      Options$Query$PurchaseDetailPageRead(
        variables: Variables$Query$PurchaseDetailPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transPurchaseId': purchaseId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransPurchaseDetails?.nodes ??
              const <
                Query$PurchaseDetailPageRead$allTransPurchaseDetails$nodes?
              >[])
        if (n != null) _record(n),
    ];
  }

  /// 親を問わない台帳の読み込み(DB のページ分け・並べ替え・絞り込み。親ごとに読まない)。
  Future<EntityPage> _ledger(
    int first,
    int offset, {
    Input$TransPurchaseDetailFilter? filter,
    List<Enum$TransPurchaseDetailsOrderBy>? orderBy,
  }) async {
    final result = await client.query$PurchaseDetailLedgerPageRead(
      Options$Query$PurchaseDetailLedgerPageRead(
        variables: Variables$Query$PurchaseDetailLedgerPageRead(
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
    final connection = result.parsedData?.allTransPurchaseDetails;
    final records = [
      for (final n in connection?.nodes ?? const [])
        if (n != null) _record(n),
    ];
    return EntityPage(records, total: connection?.totalCount ?? records.length);
  }

  static final _defaultOrder = [
    Enum$TransPurchaseDetailsOrderBy.SYMBOL_ASC,
    Enum$TransPurchaseDetailsOrderBy.TRANS_PURCHASE_DETAIL_ID_ASC,
  ];

  /// 列(項目のキー)の並べ替え。DB の列でないもの(残・通貨など)は既定のまま。
  static List<Enum$TransPurchaseDetailsOrderBy>? _orderFor(String? key, bool asc) {
    final order = switch (key) {
      'symbol' => asc ? Enum$TransPurchaseDetailsOrderBy.SYMBOL_ASC : Enum$TransPurchaseDetailsOrderBy.SYMBOL_DESC,
      'quantity' => asc ? Enum$TransPurchaseDetailsOrderBy.QUANTITY_ASC : Enum$TransPurchaseDetailsOrderBy.QUANTITY_DESC,
      'unit_price' => asc ? Enum$TransPurchaseDetailsOrderBy.UNIT_PRICE_ASC : Enum$TransPurchaseDetailsOrderBy.UNIT_PRICE_DESC,
      'period' => asc ? Enum$TransPurchaseDetailsOrderBy.PERIOD_ASC : Enum$TransPurchaseDetailsOrderBy.PERIOD_DESC,
      'cancel_quantity' => asc ? Enum$TransPurchaseDetailsOrderBy.CANCEL_QUANTITY_ASC : Enum$TransPurchaseDetailsOrderBy.CANCEL_QUANTITY_DESC,
      'stop' => asc ? Enum$TransPurchaseDetailsOrderBy.STOP_ASC : Enum$TransPurchaseDetailsOrderBy.STOP_DESC,
      _ => null,
    };
    if (order == null) return null;
    return [order, Enum$TransPurchaseDetailsOrderBy.TRANS_PURCHASE_DETAIL_ID_ASC];
  }

  @override
  Future<List<EntityRecord>> findFiltered(
    Map<String, String> filter, {
    required int take,
  }) async => (await query(EntityQuery(filter: filter, take: take))).records;

  /// 品目(`item_id`)・親(`purchase`)の絞り込みと、検索窓の文字(シンボル・品目コード・品目の名称と読み)・列の並べ替えを DB へ渡す。
  /// ほかの絞り込みの項目は取得後に絞る。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    String? id(String key) {
      final v = query.filter[key];
      return v == null || v.isEmpty ? null : v;
    }

    final item = id('item_id');
    final parent = id('purchase');
    final word = query.keyword.trim();
    final page = await _ledger(
      query.take,
      query.skip,
      filter: Input$TransPurchaseDetailFilter(
        itemId: item == null ? null : Input$UUIDFilter(equalTo: item),
        transPurchaseId: query.parentIds.isNotEmpty
            ? Input$UUIDFilter($in: query.parentIds.toList())
            : parent == null
            ? null
            : Input$UUIDFilter(equalTo: parent),
        transPurchaseDetailId: query.ids.isEmpty
            ? null
            : Input$UUIDFilter($in: query.ids.toList()),
        or: word.isEmpty
            ? null
            : [
                Input$TransPurchaseDetailFilter(
                  symbol: Input$StringFilter(includesInsensitive: word),
                ),
                Input$TransPurchaseDetailFilter(
                  vPurchaseDetailBalanceByTransPurchaseDetailId: Input$VPurchaseDetailBalanceFilter(
                    itemSearchText: Input$StringFilter(includesInsensitive: word),
                  ),
                ),
              ],
      ),
      orderBy: _orderFor(query.sortKey, query.ascending),
    );
    final rest = query.filter.entries.where(
      (e) => e.key != 'item_id' && e.key != 'purchase',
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
    // 発注明細は発注の下でしか引けない(読み込みが発注を必須にしている)ため、明細の ID から発注を引く
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transPurchaseDetailByTransPurchaseDetailId(transPurchaseDetailId: \$id) { transPurchaseId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final purchaseId =
        (result.data?['transPurchaseDetailByTransPurchaseDetailId']
                as Map?)?['transPurchaseId']
            as String?;
    if (purchaseId == null) return null;
    final rows = await _read(purchaseId, 1, 0, {
      'transPurchaseDetailId': {'equalTo': id},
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
      'transResourcePlanId': _ReadOnlyRepository.str(
        record,
        'trans_resource_plan_id',
      ),
      'restockingPurchase': _ReadOnlyRepository.yes(
        record,
        'restocking_purchase',
      ),
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'unitPrice': _ReadOnlyRepository.str(record, 'unit_price') ?? '0',
      'priceAdjustment': _ReadOnlyRepository.str(record, 'price_adjustment'),
      'fixedPrice': _ReadOnlyRepository.str(record, 'fixed_price'),
      'materialSupply': _ReadOnlyRepository.yes(record, 'material_supply'),
      'paidSupply': _ReadOnlyRepository.yes(record, 'paid_supply'),
      'period': _ReadOnlyRepository.isoDate(record, 'period'),
      'itemHistoryId': await itemHistoryId(itemId),
      'itemId': itemId,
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
      final result = await client.mutate$PurchaseDetailPageCreate(
        Options$Mutation$PurchaseDetailPageCreate(
          variables: Variables$Mutation$PurchaseDetailPageCreate.fromJson({
            ...vars,
            'transPurchaseId': parentId,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransPurchaseDetail!
          .transPurchaseDetail!
          .transPurchaseDetailId;
    } else {
      final result = await client.mutate$PurchaseDetailPageEdit(
        Options$Mutation$PurchaseDetailPageEdit(
          variables: Variables$Mutation$PurchaseDetailPageEdit.fromJson({
            ...vars,
            'transPurchaseDetailId': record.id,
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
    final result = await client.mutate$PurchaseDetailPageRemove(
      Options$Mutation$PurchaseDetailPageRemove(
        variables: Variables$Mutation$PurchaseDetailPageRemove(
          transPurchaseDetailId: id,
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

/// 受入実績。どの発注の受入かは、発注明細 → 発注の symbol(発注番号)を、読み込みのあとにまとめて引く。
class _PurchaseRecRepository extends _ReadOnlyRepository implements IEntityWarningSource {
  _PurchaseRecRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  /// 発注明細の ID → 発注番号(発注の symbol)。
  Future<Map<String, String>> _purchaseSymbols(Set<String> detailIds) async {
    if (detailIds.isEmpty) return const {};
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$ids: [UUID!]) { allTransPurchaseDetails(filter: {transPurchaseDetailId: {in: \$ids}}) { nodes { transPurchaseDetailId transPurchaseByTransPurchaseId { symbol } } } }',
        ),
        variables: {'ids': detailIds.toList()},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allTransPurchaseDetails'] as Map?)?['nodes'] as List? ??
        const [];
    return {
      for (final n in nodes.cast<Map>())
        n['transPurchaseDetailId'] as String: _ReadOnlyRepository.text(
          (n['transPurchaseByTransPurchaseId'] as Map?)?['symbol'],
        ),
    };
  }

  /// 登録の入力中(発注明細を選んだ時点)に、スキップの警告を引く。警告のみで保存は止めない。
  @override
  Future<Map<String, String>> warningsFor(Map<String, String> values) async {
    final id = values['trans_purchase_detail_id'] ?? '';
    if (id.isEmpty) return const {};
    return {'skipwarn': (await _skipSymbols({id}))[id] ?? ''};
  }

  /// 発注明細の ID → スキップしている工程の symbol(前の工程に実績が無い外注の作業指示だけ。警告のみ)。
  Future<Map<String, String>> _skipSymbols(Set<String> detailIds) async {
    if (detailIds.isEmpty) return const {};
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$ids: [UUID!]) { allTransWorkPlans(filter: {transPurchaseDetailId: {in: \$ids}, remove: {equalTo: false}}) { nodes { transPurchaseDetailId vWorkPlanSkipByTransWorkPlanId { skippedBefore skippedSymbols } } } }',
        ),
        variables: {'ids': detailIds.toList()},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes = (result.data?['allTransWorkPlans'] as Map?)?['nodes'] as List? ?? const [];
    final out = <String, String>{};
    for (final n in nodes.cast<Map>()) {
      final s = n['vWorkPlanSkipByTransWorkPlanId'] as Map?;
      if (s?['skippedBefore'] != true) continue;
      final id = n['transPurchaseDetailId'] as String;
      out[id] = [if (out[id] != null) out[id]!, _ReadOnlyRepository.text(s!['skippedSymbols'])].join(' / ');
    }
    return out;
  }

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchaseRecLedgerPageRead(
      Options$Query$PurchaseRecLedgerPageRead(
        variables: Variables$Query$PurchaseRecLedgerPageRead.fromJson({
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
    final nodes = [
      for (final n
          in result.parsedData?.allTransPurchaseRecs?.nodes ??
              const <
                Query$PurchaseRecLedgerPageRead$allTransPurchaseRecs$nodes?
              >[])
        if (n != null) n,
    ];
    final symbols = await _purchaseSymbols({
      for (final n in nodes) n.transPurchaseDetailId,
    });
    final skips = await _skipSymbols({for (final n in nodes) n.transPurchaseDetailId});
    return [
      for (final n in nodes)
        EntityRecord(
          id: n.transPurchaseRecId,
          parentId: n.transPurchaseDetailId,
          values: {
            ...entityUpdaterValue(n),
            'purchase_symbol': symbols[n.transPurchaseDetailId] ?? '',
            'skipwarn': skips[n.transPurchaseDetailId] ?? '',
            'trans_purchase_detail_id': _ReadOnlyRepository.text(
              n.transPurchaseDetailId,
            ),
            'receive_at': _ReadOnlyRepository.date(n.receiveAt),
            'quantity': _ReadOnlyRepository.number(n.quantity),
            'remarks': _ReadOnlyRepository.text(n.remarks),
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
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transPurchaseRecId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final vars = <String, dynamic>{
      'transPurchaseDetailId': _ReadOnlyRepository.str(
        record,
        'trans_purchase_detail_id',
      ),
      'receiveAt': _ReadOnlyRepository.isoDate(record, 'receive_at'),
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    String id;
    if (record.id.isEmpty) {
      final result = await client.mutate$PurchaseRecPageCreate(
        Options$Mutation$PurchaseRecPageCreate(
          variables: Variables$Mutation$PurchaseRecPageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransPurchaseRec!
          .transPurchaseRec!
          .transPurchaseRecId;
    } else {
      final au = await updater();
      final result = await client.mutate$PurchaseRecPageEdit(
        Options$Mutation$PurchaseRecPageEdit(
          variables: Variables$Mutation$PurchaseRecPageEdit.fromJson({
            ...vars,
            'transPurchaseRecId': record.id,
            if (au != null) 'updateUserId': au.staffId,
            if (au != null) 'updateUserHistoryId': au.staffHistoryId,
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
    final result = await client.mutate$PurchaseRecPageRemove(
      Options$Mutation$PurchaseRecPageRemove(
        variables: Variables$Mutation$PurchaseRecPageRemove(
          transPurchaseRecId: id,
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

/// 非計上。登録・更新・削除(論理削除)ができる。
class _UnrecRepository extends _ReadOnlyRepository {
  _UnrecRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$UnrecognizedPageRead(
      Options$Query$UnrecognizedPageRead(
        variables: Variables$Query$UnrecognizedPageRead.fromJson({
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
          in result.parsedData?.allTransUnrecognizeds?.nodes ??
              const <Query$UnrecognizedPageRead$allTransUnrecognizeds$nodes?>[])
        if (n != null)
          EntityRecord(
            id: n.transUnrecognizedId,
            values: {
              ...entityUpdaterValue(n),
              'symbol': _ReadOnlyRepository.text(n.symbol),
              'decision_date': _ReadOnlyRepository.date(n.decisionDate),
              'deadline': _ReadOnlyRepository.date(n.deadline),
              'expected_completion_date': _ReadOnlyRepository.date(
                n.expectedCompletionDate,
              ),
              'planned_shipping_date': _ReadOnlyRepository.date(
                n.plannedShippingDate,
              ),
              'remarks': _ReadOnlyRepository.text(n.remarks),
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
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transUnrecognizedId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    validate(record);
    final vars = <String, dynamic>{
      'decisionDate': _ReadOnlyRepository.isoDate(record, 'decision_date'),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'expectedCompletionDate': _ReadOnlyRepository.isoDate(
        record,
        'expected_completion_date',
      ),
      'plannedShippingDate': _ReadOnlyRepository.isoDate(
        record,
        'planned_shipping_date',
      ),
      'remarks': _ReadOnlyRepository.str(record, 'remarks'),
    };
    final au = await updater();
    if (au != null) {
      vars['updateUserId'] = au.staffId;
      vars['updateUserHistoryId'] = au.staffHistoryId;
    }
    String id;
    if (record.id.isEmpty) {
      final result = await client.mutate$UnrecognizedPageCreate(
        Options$Mutation$UnrecognizedPageCreate(
          variables: Variables$Mutation$UnrecognizedPageCreate.fromJson(vars),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransUnrecognized!
          .transUnrecognized!
          .transUnrecognizedId;
    } else {
      final result = await client.mutate$UnrecognizedPageEdit(
        Options$Mutation$UnrecognizedPageEdit(
          variables: Variables$Mutation$UnrecognizedPageEdit.fromJson({
            ...vars,
            'transUnrecognizedId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(remove = true)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$UnrecognizedPageRemove(
      Options$Mutation$UnrecognizedPageRemove(
        variables: Variables$Mutation$UnrecognizedPageRemove(
          transUnrecognizedId: id,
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

/// 非計上明細。非計上の下でしか引けない(読み込みが非計上を必須にしている)。
class _UnrecDetailRepository extends _ReadOnlyRepository {
  _UnrecDetailRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    String unrecId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$UnrecognizedDetailPageRead(
      Options$Query$UnrecognizedDetailPageRead(
        variables: Variables$Query$UnrecognizedDetailPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transUnrecognizedId': unrecId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransUnrecognizedDetails?.nodes ??
              const <
                Query$UnrecognizedDetailPageRead$allTransUnrecognizedDetails$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: n.transUnrecognizedDetailId,
            parentId: n.transUnrecognizedId,
            values: {
              ...entityUpdaterValue(n),
              // 定義に項目は無いが、他の実体から選ぶときの表示(番号)に使う
              'symbol': _ReadOnlyRepository.text(n.symbol),
              'item_id': _ReadOnlyRepository.text(n.itemId),
              'quantity': _ReadOnlyRepository.number(n.quantity),
              'unit_price': _ReadOnlyRepository.number(n.unitPrice),
              'price_adjustment': _ReadOnlyRepository.number(n.priceAdjustment),
              'fixed_price': _ReadOnlyRepository.number(n.fixedPrice),
              'material_supply': _ReadOnlyRepository.yesNo(n.materialSupply),
              'paid_supply': _ReadOnlyRepository.yesNo(n.paidSupply),
              'deadline': _ReadOnlyRepository.date(n.deadline),
              'remarks': _ReadOnlyRepository.text(n.remarks),
            },
          ),
    ];
  }

  /// 親(非計上)が決まらない一覧(参照の選択肢)は、非計上ごとに読んでまとめる(読み込みが非計上を必須にしているため)。
  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query { allTransUnrecognizeds(filter: {remove: {equalTo: false}}) { nodes { transUnrecognizedId } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final ids = [
      for (final n
          in ((result.data?['allTransUnrecognizeds'] as Map?)?['nodes']
                      as List? ??
                  const [])
              .cast<Map>())
        n['transUnrecognizedId'] as String,
    ];
    final rows = <EntityRecord>[];
    for (var i = 0; i < ids.length; i += 10) {
      final part = await Future.wait([
        for (final id in ids.skip(i).take(10)) _read(id, 200, 0, const {}),
      ]);
      for (final r in part) {
        rows.addAll(r);
      }
    }
    return skip >= rows.length ? const [] : rows.skip(skip).take(take).toList();
  }

  @override
  Future<EntityRecord?> findById(String id) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transUnrecognizedDetailByTransUnrecognizedDetailId(transUnrecognizedDetailId: \$id) { transUnrecognizedId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final unrecId =
        (result.data?['transUnrecognizedDetailByTransUnrecognizedDetailId']
                as Map?)?['transUnrecognizedId']
            as String?;
    if (unrecId == null) return null;
    final rows = await _read(unrecId, 1, 0, {
      'transUnrecognizedDetailId': {'equalTo': id},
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
      'quantity': _ReadOnlyRepository.str(record, 'quantity'),
      'unitPrice': _ReadOnlyRepository.str(record, 'unit_price') ?? '0',
      'priceAdjustment': _ReadOnlyRepository.str(record, 'price_adjustment'),
      'fixedPrice': _ReadOnlyRepository.str(record, 'fixed_price'),
      'materialSupply': _ReadOnlyRepository.yes(record, 'material_supply'),
      'paidSupply': _ReadOnlyRepository.yes(record, 'paid_supply'),
      'deadline': _ReadOnlyRepository.isoDate(record, 'deadline'),
      'itemHistoryId': await itemHistoryId(itemId),
      'itemId': itemId,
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
      final result = await client.mutate$UnrecognizedDetailPageCreate(
        Options$Mutation$UnrecognizedDetailPageCreate(
          variables: Variables$Mutation$UnrecognizedDetailPageCreate.fromJson({
            ...vars,
            'transUnrecognizedId': parentId,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransUnrecognizedDetail!
          .transUnrecognizedDetail!
          .transUnrecognizedDetailId;
    } else {
      final result = await client.mutate$UnrecognizedDetailPageEdit(
        Options$Mutation$UnrecognizedDetailPageEdit(
          variables: Variables$Mutation$UnrecognizedDetailPageEdit.fromJson({
            ...vars,
            'transUnrecognizedDetailId': record.id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(remove = true)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$UnrecognizedDetailPageRemove(
      Options$Mutation$UnrecognizedDetailPageRemove(
        variables: Variables$Mutation$UnrecognizedDetailPageRemove(
          transUnrecognizedDetailId: id,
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

/// 受入明細 = 受入実績ビジター(受入実績に結び付いた棚ビジター)。読み取り専用。
/// 数量は棚ビジターの値(受入実績ビジターは数量を持たない)。登録は受入の流れ(バーコードの受入検品)が行う。
class _PurchaseLineRepository extends _ReadOnlyRepository {
  _PurchaseLineRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    String recId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchaseRecVisiterLedgerPageRead(
      Options$Query$PurchaseRecVisiterLedgerPageRead(
        variables: Variables$Query$PurchaseRecVisiterLedgerPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transPurchaseRecId': recId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransPurchaseRecVisiters?.nodes ??
              const <
                Query$PurchaseRecVisiterLedgerPageRead$allTransPurchaseRecVisiters$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: n.transPurchaseRecVisiterId,
            parentId: n.transPurchaseRecId,
            values: {
              ...entityUpdaterValue(n),
              'visiter_symbol': _ReadOnlyRepository.text(n.visiter?.symbol),
              'quantity': _ReadOnlyRepository.number(n.visiter?.quantity),
              'remarks': _ReadOnlyRepository.text(n.remarks),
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
  }) async => const [];

  @override
  Future<EntityRecord?> findById(String id) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transPurchaseRecVisiterByTransPurchaseRecVisiterId(transPurchaseRecVisiterId: \$id) { transPurchaseRecId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final recId =
        (result.data?['transPurchaseRecVisiterByTransPurchaseRecVisiterId']
                as Map?)?['transPurchaseRecId']
            as String?;
    if (recId == null) return null;
    final rows = await _read(recId, 1, 0, {
      'transPurchaseRecVisiterId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async =>
      parentId == null ? const [] : _read(parentId, 200, 0, const {});
}

/// 発注品目成績書。受入実績の下で、登録・更新・削除(論理削除)ができる。
class _PurchaseCertRepository extends _ReadOnlyRepository {
  _PurchaseCertRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    String recId,
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchaseRecCertificationPageRead(
      Options$Query$PurchaseRecCertificationPageRead(
        variables: Variables$Query$PurchaseRecCertificationPageRead.fromJson({
          'first': first,
          'offset': offset,
          'languageCodeId': await language.id,
          'transPurchaseRecId': recId,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allTransPurchaseCertifications?.nodes ??
              const <
                Query$PurchaseRecCertificationPageRead$allTransPurchaseCertifications$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: n.transPurchaseCertificationId,
            parentId: n.transPurchaseRecId,
            values: {
              ...entityUpdaterValue(n),
              'trans_certificate_id': _ReadOnlyRepository.text(
                n.transCertificateId,
              ),
              'remarks': _ReadOnlyRepository.text(n.remarks),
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
  }) async => const [];

  @override
  Future<EntityRecord?> findById(String id) async {
    final result = await client.query(
      QueryOptions(
        document: gql(
          'query(\$id: UUID!) { transPurchaseCertificationByTransPurchaseCertificationId(transPurchaseCertificationId: \$id) { transPurchaseRecId } }',
        ),
        variables: {'id': id},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final recId =
        (result.data?['transPurchaseCertificationByTransPurchaseCertificationId']
                as Map?)?['transPurchaseRecId']
            as String?;
    if (recId == null) return null;
    final rows = await _read(recId, 1, 0, {
      'transPurchaseCertificationId': {'equalTo': id},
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
      'transCertificateId': _ReadOnlyRepository.str(
        record,
        'trans_certificate_id',
      ),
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
      final result = await client.mutate$PurchaseRecCertificationPageCreate(
        Options$Mutation$PurchaseRecCertificationPageCreate(
          variables:
              Variables$Mutation$PurchaseRecCertificationPageCreate.fromJson({
                ...vars,
                'transPurchaseRecId': parentId,
              }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = result
          .parsedData!
          .createTransPurchaseCertification!
          .transPurchaseCertification!
          .transPurchaseCertificationId;
    } else {
      final result = await client.mutate$PurchaseRecCertificationPageEdit(
        Options$Mutation$PurchaseRecCertificationPageEdit(
          variables:
              Variables$Mutation$PurchaseRecCertificationPageEdit.fromJson({
                ...vars,
                'transPurchaseCertificationId': record.id,
              }),
        ),
      );
      final e = result.exception;
      if (e != null) throw e;
      id = record.id;
    }
    return (await findById(id)) ?? record;
  }

  /// 論理削除(remove = true)。物理削除はしない。
  @override
  Future<void> remove(String id) async {
    final au = await updater();
    final result = await client.mutate$PurchaseRecCertificationPageRemove(
      Options$Mutation$PurchaseRecCertificationPageRemove(
        variables: Variables$Mutation$PurchaseRecCertificationPageRemove(
          transPurchaseCertificationId: id,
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

/// 未引当の発注明細(DB のビュー `v_purchase_detail_unreserved`)。引当済み・未引当はビューの列で、画面で計算しない。読み取り専用。
class _PurchaseUnreservedRepository extends _ReadOnlyRepository {
  _PurchaseUnreservedRepository(
    super.definition,
    super.client,
    super.language, {
    super.auditUser,
  });

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$PurchaseDetailUnreservedPageRead(
      Options$Query$PurchaseDetailUnreservedPageRead(
        variables: Variables$Query$PurchaseDetailUnreservedPageRead.fromJson({
          'first': first,
          'offset': offset,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return [
      for (final n
          in result.parsedData?.allVPurchaseDetailUnreserveds?.nodes ??
              const <
                Query$PurchaseDetailUnreservedPageRead$allVPurchaseDetailUnreserveds$nodes?
              >[])
        if (n != null)
          EntityRecord(
            id: n.transPurchaseDetailId,
            values: {
              'symbol': _ReadOnlyRepository.text(n.symbol),
              'mstr_item_id': _ReadOnlyRepository.text(n.mstrItemId),
              'quantity': _ReadOnlyRepository.number(n.quantity),
              'reserved': _ReadOnlyRepository.number(n.reserved),
              'unreserved': _ReadOnlyRepository.number(n.unreserved),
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
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'transPurchaseDetailId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];
}
