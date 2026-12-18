import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUserSource;
import 'package:simulation_model/simulation_model.dart';

/// 条件の取得元と MRP の事前検証の窓口。画面は、この型だけを知る。
abstract interface class ISimulationGateway {
  /// `simulation_snapshot`(DB の関数)の戻り。[horizonDays] は期間(日)。
  Future<Map<String, Object?>> snapshot({required int horizonDays});

  /// `sim_mrp_preview`(DB の関数)の戻り。運用の表は何も変わらない(巻き戻す)。
  /// [candidates] は、顧客(`stakeholder_id`)・品目(`item_id`)・数量・納期(`deadline`)を持つ。
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates});

  /// 結果の保存(`sim_save`。追記のみ)。[snapshot] は条件(候補を含む)、[result] は結果(`answer_due`・`summary` を持てる)。
  Future<void> saveRun({required Map<String, Object?> snapshot, required Map<String, Object?> result, String? remarks});

  /// 保存した結果の一覧(新しい順)。
  Future<List<SavedRun>> listRuns();

  /// 見積の登録(`quotation_register`)。[details] は明細の配列(item_id・quantity が必須)。
  Future<void> registerQuotation({
    required String customerId,
    required List<Map<String, Object?>> details,
    DateTime? validUntil,
    bool submit = false,
    String? remarks,
    String? parentId,
  });

  /// 見積の明細(1 見積分)。
  Future<List<QuotationDetailRow>> listQuotationDetails(String quotationId);

  /// 失注・取り下げの印を付ける(戻すときは false)。受注済みは DB が止める。
  Future<void> setQuotationLost({required String quotationId, required bool lost});

  /// 見積の一覧(新しい順)。
  Future<List<QuotationRow>> listQuotations();

  /// 顧客の一覧(コード順。名称は言語コードの値)。
  Future<List<CustomerOption>> listCustomers();

  /// アプリの設定(`info_app.settings`)の全体。無いとき空。
  Future<Map<String, Object?>> loadSettings();

  /// アプリの設定の全体を書き戻す(書き込みは管理者だけ。DB も止める)。
  Future<void> saveSettings(Map<String, Object?> settings);

  /// 見積 → 受注(`quotation_to_order`)。受注の番号を返す。
  Future<String> quotationToOrder({required String quotationId, String? orderNumber});
}

/// 顧客の選択肢(コードと名称)。
class CustomerOption {
  const CustomerOption({required this.id, required this.code, this.name = ''});
  final String id;
  final String code;
  final String name;

  /// 画面に出す文字(名称があれば「コード 名称」、無ければコード)。
  String get label => name.isEmpty ? code : '$code $name';
}

/// 見積の一覧の 1 行。
class QuotationRow {
  const QuotationRow({
    required this.id,
    this.stakeholderId = '',
    required this.symbol,
    required this.quotedAt,
    required this.ordered,
    required this.lost,
    this.validUntil,
    this.submittedAt,
    this.remarks,
    this.approvalRequired = false,
  });
  final String id;

  /// 承認の実行が付いている(承認が済むまで受注にできない)。
  final bool approvalRequired;

  /// 顧客(利害関係者)の ID。
  final String stakeholderId;
  final String symbol;
  final DateTime? quotedAt;
  final DateTime? validUntil;
  final DateTime? submittedAt;
  final bool ordered;
  final bool lost;
  final String? remarks;
}

/// 見積の明細の 1 行(提出時の値)。
class QuotationDetailRow {
  const QuotationDetailRow({
    required this.itemId,
    required this.quantity,
    this.unitPrice,
    this.express = false,
    this.desiredDue,
    this.answerDue,
  });
  final String itemId;
  final double quantity;
  final double? unitPrice;
  final bool express;
  final DateTime? desiredDue;
  final DateTime? answerDue;
}

/// 保存した 1 回のシミュレーション(一覧の 1 行)。
class SavedRun {
  const SavedRun({
    required this.id,
    required this.symbol,
    required this.runAt,
    required this.horizonDays,
    required this.mrpPreview,
    this.answerDue,
    this.remarks,
    this.summary = const {},
  });
  final String id;
  final String symbol;
  final DateTime? runAt;
  final int horizonDays;
  final bool mrpPreview;
  final DateTime? answerDue;
  final String? remarks;
  final Map<String, Object?> summary;
}

/// 設定を書き換えられるか(管理者だけ。アプリが差し込む。既定は false)。
final simulationCanManageProvider = Provider<bool>((ref) => false);

/// 取得元の差し込み口。アプリが上書きする(既定は未設定で、使うと例外)。
final simulationGatewayProvider = Provider<ISimulationGateway>(
  (ref) => throw StateError('simulationGatewayProvider が設定されていません'),
);

/// GraphQL 版(`simulation_model`)。MRP の事前検証は待ち時間が長くなるため、時間の上限を長くする。
///
/// パターン: Adapter(生成されたモデルと、画面の [ISimulationGateway] を変換する)
class GraphqlSimulationGateway implements ISimulationGateway {
  GraphqlSimulationGateway(this.client, {this.auditUser, this.languageCode = 'ja'});

  /// 名称を読む言語(言語コード。既定 ja)。
  final String languageCode;

  final GraphQLClient client;

  /// 設定の書き込みの更新者(ログイン中の担当者)。
  final AuditUserSource? auditUser;
  String? _infoAppId;

  @override
  Future<Map<String, Object?>> snapshot({required int horizonDays}) async {
    final result = await client.query(
      QueryOptions(
        document: documentNodeQuerySimulationSnapshotPageCall,
        variables: Variables$Query$SimulationSnapshotPageCall(pHorizonDays: horizonDays).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final data = Query$SimulationSnapshotPageCall.fromJson(Map<String, dynamic>.from(result.data!));
    final s = data.simulationSnapshot;
    if (s is! Map) throw StateError('条件を読み込めませんでした');
    return Map<String, Object?>.from(s);
  }

  @override
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates}) async {
    final result = await client.mutate(
      MutationOptions(
        document: documentNodeMutationSimMrpPreviewPageCall,
        variables: Variables$Mutation$SimMrpPreviewPageCall(pCandidates: candidates).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final data = Mutation$SimMrpPreviewPageCall.fromJson(Map<String, dynamic>.from(result.data!));
    final j = data.simMrpPreview?.json;
    if (j is! Map) throw StateError('MRP の事前検証の結果を読み込めませんでした');
    return Map<String, Object?>.from(j);
  }

  @override
  Future<void> saveRun({required Map<String, Object?> snapshot, required Map<String, Object?> result, String? remarks}) async {
    final r = await client.mutate(
      MutationOptions(
        document: documentNodeMutationSimSavePageCall,
        variables: Variables$Mutation$SimSavePageCall(pSnapshot: snapshot, pResult: result, pRemarks: remarks).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }

  @override
  Future<List<SavedRun>> listRuns() async {
    final r = await client.query(
      QueryOptions(
        document: documentNodeQuerySimRunPageRead,
        variables: Variables$Query$SimRunPageRead(first: 50).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final data = Query$SimRunPageRead.fromJson(Map<String, dynamic>.from(r.data!));
    return [
      for (final n in data.allSimRuns?.nodes ?? const [])
        if (n != null)
          SavedRun(
            id: n.simRunId,
            symbol: n.symbol ?? '',
            runAt: n.runAt,
            horizonDays: n.horizonDays,
            mrpPreview: n.mrpPreview,
            answerDue: n.answerDue,
            remarks: n.remarks,
            summary: n.summary is Map ? Map<String, Object?>.from(n.summary as Map) : const {},
          ),
    ];
  }

  @override
  Future<void> registerQuotation({
    required String customerId,
    required List<Map<String, Object?>> details,
    DateTime? validUntil,
    bool submit = false,
    String? remarks,
    String? parentId,
  }) async {
    final r = await client.mutate(
      MutationOptions(
        document: documentNodeMutationQuotationRegisterPageCall,
        variables: Variables$Mutation$QuotationRegisterPageCall(
          pStakeholderId: customerId,
          pDetails: details,
          pValidUntil: validUntil?.toIso8601String().substring(0, 10),
          pSubmit: submit,
          pRemarks: remarks,
          pParentId: parentId,
        ).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }

  @override
  Future<List<QuotationRow>> listQuotations() async {
    final r = await client.query(
      QueryOptions(
        document: documentNodeQueryQuotationPageRead,
        variables: Variables$Query$QuotationPageRead(first: 50).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final data = Query$QuotationPageRead.fromJson(Map<String, dynamic>.from(r.data!));
    return [
      for (final n in data.allTransQuotations?.nodes ?? const [])
        if (n != null)
          QuotationRow(
            id: n.transQuotationId,
            stakeholderId: n.stakeholderId,
            symbol: n.symbol ?? '',
            quotedAt: n.quotedAt,
            validUntil: n.validUntil == null ? null : DateTime.tryParse(n.validUntil!),
            submittedAt: n.submittedAt,
            ordered: n.ordered,
            lost: n.lost,
            remarks: n.remarks,
            approvalRequired: n.transApprovalPatternId != null,
          ),
    ];
  }

  @override
  Future<List<QuotationDetailRow>> listQuotationDetails(String quotationId) async {
    final r = await client.query(
      QueryOptions(
        document: documentNodeQueryQuotationDetailPageRead,
        variables: Variables$Query$QuotationDetailPageRead(
          first: 100,
          filter: Input$TransQuotationDetailFilter(transQuotationId: Input$UUIDFilter(equalTo: quotationId)),
        ).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final data = Query$QuotationDetailPageRead.fromJson(Map<String, dynamic>.from(r.data!));
    final rows = [
      for (final n in data.allTransQuotationDetails?.nodes ?? const [])
        if (n != null)
          (
            symbol: n.symbol ?? '',
            row: QuotationDetailRow(
              itemId: n.itemId,
              quantity: double.tryParse(n.quantity) ?? 0,
              unitPrice: n.unitPrice == null ? null : double.tryParse(n.unitPrice!),
              express: n.express,
              desiredDue: n.desiredDue,
              answerDue: n.answerDue,
            ),
          ),
    ]..sort((a, b) => a.symbol.compareTo(b.symbol));
    return [for (final x in rows) x.row];
  }

  @override
  Future<void> setQuotationLost({required String quotationId, required bool lost}) async {
    final user = auditUser == null ? null : await auditUser!();
    final r = await client.mutate(
      MutationOptions(
        document: documentNodeMutationQuotationLostPageEdit,
        variables: Variables$Mutation$QuotationLostPageEdit(
          transQuotationId: quotationId,
          lost: lost,
          updateUserId: user?.staffId,
          updateUserHistoryId: user?.staffHistoryId,
        ).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }

  String? _languageId;

  Future<String> _language() async {
    if (_languageId != null) return _languageId!;
    final r = await client.query(
      QueryOptions(
        document: gql('query { allSharedLanguageCodes(first: 20, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }'),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final nodes = (r.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ?? const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == languageCode.toLowerCase()) {
        return _languageId = n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード $languageCode が見つかりません');
  }

  @override
  Future<List<CustomerOption>> listCustomers() async {
    final r = await client.query(
      QueryOptions(
        document: documentNodeQuerySimulationCustomerPageRead,
        variables: {'first': 1000, 'languageCodeId': await _language(), 'orderBy': ['CODE_ASC']},
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final nodes = (r.data?['allMstrStakeholders'] as Map?)?['nodes'] as List? ?? const [];
    String name(Object? labels) {
      final dict = (labels as Map?)?['sharedDictionaryBySharedDictionaryNameId'];
      final ns = ((dict as Map?)?['value'] as Map?)?['nodes'] as List?;
      return ns == null || ns.isEmpty ? '' : '${(ns.first as Map)['dictionaryValue'] ?? ''}';
    }

    return [
      for (final n in nodes.whereType<Map>())
        CustomerOption(id: '${n['mstrStakeholderId']}', code: '${n['code'] ?? ''}', name: name(n['labels'])),
    ];
  }

  @override
  Future<Map<String, Object?>> loadSettings() async {
    final r = await client.query(
      QueryOptions(
        document: documentNodeQuerySimulationSettingsPageRead,
        variables: Variables$Query$SimulationSettingsPageRead(first: 1).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final data = Query$SimulationSettingsPageRead.fromJson(Map<String, dynamic>.from(r.data!));
    final node = (data.allInfoApps?.nodes ?? const []).firstOrNull;
    if (node == null) return {};
    _infoAppId = node.infoAppId;
    final s = node.settings;
    return s is Map ? Map<String, Object?>.from(s) : {};
  }

  @override
  Future<void> saveSettings(Map<String, Object?> settings) async {
    if (_infoAppId == null) await loadSettings();
    final id = _infoAppId;
    if (id == null) throw StateError('info_app が見つかりません');
    final user = auditUser == null ? null : await auditUser!();
    final r = await client.mutate(
      MutationOptions(
        document: documentNodeMutationSimulationSettingsPageEdit,
        variables: Variables$Mutation$SimulationSettingsPageEdit(
          infoAppId: id,
          settings: settings,
          updateUserId: user?.staffId,
          updateUserHistoryId: user?.staffHistoryId,
        ).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
  }

  @override
  Future<String> quotationToOrder({required String quotationId, String? orderNumber}) async {
    final r = await client.mutate(
      MutationOptions(
        document: documentNodeMutationQuotationToOrderPageCall,
        variables: Variables$Mutation$QuotationToOrderPageCall(pQuotationId: quotationId, pOrderNumber: orderNumber).toJson(),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = r.exception;
    if (e != null) throw e;
    final data = Mutation$QuotationToOrderPageCall.fromJson(Map<String, dynamic>.from(r.data!));
    return data.quotationToOrder?.transOrder?.orderNumber ?? '';
  }
}

/// メモリ上の見本(サーバーに接続しない確認用)。
class SampleSimulationGateway implements ISimulationGateway {
  SampleSimulationGateway(this.snapshotJson, {this.preview, this.customers = const []});

  /// 顧客の見本(無いときは、受注の顧客の ID をコードにして名称なし)。
  final List<CustomerOption> customers;

  final Map<String, Object?> snapshotJson;
  final Map<String, Object?>? preview;
  final List<SavedRun> _saved = [];

  @override
  Future<Map<String, Object?>> snapshot({required int horizonDays}) async => snapshotJson;

  @override
  Future<Map<String, Object?>> mrpPreview({required List<Map<String, Object?>> candidates}) async =>
      preview ??
      {
        'run': <String, Object?>{},
        'suggestion': [],
        'pegging': [],
        'load': [],
        'candidate_detail': List.filled(candidates.length, null),
        'rolled_back': true,
      };

  @override
  Future<void> saveRun({required Map<String, Object?> snapshot, required Map<String, Object?> result, String? remarks}) async {
    final n = _saved.length + 1;
    final due = result['answer_due'];
    _saved.insert(
      0,
      SavedRun(
        id: 'sample-run-$n',
        symbol: 'SAMPLE-${n.toString().padLeft(4, '0')}',
        runAt: DateTime.now(),
        horizonDays: (snapshot['horizon_days'] as num?)?.toInt() ?? 365,
        mrpPreview: false,
        answerDue: due is String ? DateTime.tryParse(due) : null,
        remarks: remarks,
        summary: result['summary'] is Map ? Map<String, Object?>.from(result['summary'] as Map) : const {},
      ),
    );
  }

  @override
  Future<List<SavedRun>> listRuns() async => List.of(_saved);

  final List<QuotationRow> _quotations = [];
  final Map<String, List<QuotationDetailRow>> _details = {};
  Map<String, Object?> _settings = {};

  @override
  Future<Map<String, Object?>> loadSettings() async => Map<String, Object?>.from(_settings);

  @override
  Future<void> saveSettings(Map<String, Object?> settings) async {
    _settings = Map<String, Object?>.from(settings);
  }

  @override
  Future<void> registerQuotation({
    required String customerId,
    required List<Map<String, Object?>> details,
    DateTime? validUntil,
    bool submit = false,
    String? remarks,
    String? parentId,
  }) async {
    final n = _quotations.length + 1;
    _details['sample-quotation-$n'] = [
      for (final d in details)
        QuotationDetailRow(
          itemId: d['item_id'] as String,
          quantity: (d['quantity'] as num).toDouble(),
          unitPrice: (d['unit_price'] as num?)?.toDouble(),
          express: d['express'] == true,
          desiredDue: DateTime.tryParse('${d['desired_due'] ?? ''}'),
          answerDue: DateTime.tryParse('${d['answer_due'] ?? ''}'),
        ),
    ];
    _quotations.insert(
      0,
      QuotationRow(
        id: 'sample-quotation-$n',
        stakeholderId: customerId,
        symbol: 'QUOTE-${n.toString().padLeft(4, '0')}',
        quotedAt: DateTime.now(),
        validUntil: validUntil,
        submittedAt: submit ? DateTime.now() : null,
        ordered: false,
        lost: false,
        remarks: remarks,
      ),
    );
  }

  @override
  Future<List<QuotationRow>> listQuotations() async => List.of(_quotations);

  @override
  Future<List<QuotationDetailRow>> listQuotationDetails(String quotationId) async => List.of(_details[quotationId] ?? const []);

  @override
  Future<void> setQuotationLost({required String quotationId, required bool lost}) async {
    final i = _quotations.indexWhere((q) => q.id == quotationId);
    if (i < 0) throw StateError('見積が見つかりません');
    final q = _quotations[i];
    if (q.ordered) throw StateError('受注済みの見積は失注にできません');
    _quotations[i] = QuotationRow(
      id: q.id,
      stakeholderId: q.stakeholderId,
      symbol: q.symbol,
      quotedAt: q.quotedAt,
      validUntil: q.validUntil,
      submittedAt: q.submittedAt,
      ordered: false,
      lost: lost,
      remarks: q.remarks,
      approvalRequired: q.approvalRequired,
    );
  }

  @override
  Future<List<CustomerOption>> listCustomers() async {
    if (customers.isNotEmpty) return customers;
    final ids = <String>{};
    for (final o in (snapshotJson['open_order'] as List? ?? const [])) {
      final c = o is Map ? o['customer_id'] : null;
      if (c is String) ids.add(c);
    }
    return [for (final id in ids) CustomerOption(id: id, code: id.length > 8 ? id.substring(0, 8) : id)];
  }

  @override
  Future<String> quotationToOrder({required String quotationId, String? orderNumber}) async {
    final i = _quotations.indexWhere((q) => q.id == quotationId);
    if (i < 0) throw StateError('見積が見つかりません');
    final q = _quotations[i];
    if (q.ordered || q.lost) throw StateError('受注にできない見積です');
    _quotations[i] = QuotationRow(
      id: q.id,
      stakeholderId: q.stakeholderId,
      symbol: q.symbol,
      quotedAt: q.quotedAt,
      validUntil: q.validUntil,
      submittedAt: q.submittedAt,
      ordered: true,
      lost: false,
      remarks: q.remarks,
      approvalRequired: q.approvalRequired,
    );
    return orderNumber ?? q.symbol;
  }
}

/// 画面の確認用の見本の顧客。
const demoSimulationCustomers = [
  CustomerOption(id: 'demo-customer-0001', code: 'C-001', name: 'デモ顧客'),
];

/// 画面の確認用の見本の条件(今日から始まる。設備 2 台・品目 3 つ・受注 4 件。サーバーに接続しない)。
Map<String, Object?> demoSimulationSnapshot({DateTime? today, int horizonDays = 365}) {
  final t = today ?? DateTime.now();
  final day0 = DateTime.utc(t.year, t.month, t.day);
  String ymd(DateTime d) => d.toIso8601String().substring(0, 10);
  final days = <Map<String, Object?>>[];
  for (final eq in ['demo-eq-1', 'demo-eq-2']) {
    for (var i = 0; i <= horizonDays; i++) {
      final d = day0.add(Duration(days: i));
      final off = d.weekday >= 6;
      days.add({
        'equipment_id': eq,
        'work_date': ymd(d),
        'start_time': '08:00:00',
        'work_hours': off ? 0 : 8,
        'holiday': off,
      });
    }
  }
  Map<String, Object?> route(String item, String code, int seq, String task, double hours, List<String> eqs) => {
        'item_id': item,
        'item_code': code,
        'sequence': seq,
        'task_id': task,
        'standard_hours': hours,
        'equipment_ids': eqs,
        'outsourceable': false,
        'fully_outsourced': false,
      };
  Map<String, Object?> order(int n, String item, double q, int dueDays) => {
        'trans_order_detail_id': 'demo-order-$n',
        'symbol': 'DEMO-$n',
        'item_id': item,
        'customer_id': 'demo-customer-0001',
        'open_quantity': q,
        'stop': false,
        'due_at': '${ymd(day0.add(Duration(days: dueDays)))}T00:00:00',
      };
  return {
    'generated_at': '${ymd(day0)}T07:00:00',
    'horizon_days': horizonDays,
    'settings': <String, Object?>{},
    'candidate': [],
    'equipment': [
      {'equipment_id': 'demo-eq-1', 'equipment_code': 'DEMO-EQ1'},
      {'equipment_id': 'demo-eq-2', 'equipment_code': 'DEMO-EQ2'},
    ],
    'equipment_day': days,
    'item_route': [
      route('demo-a', 'DEMO-A', 1, 'cut', 6, ['demo-eq-1']),
      route('demo-a', 'DEMO-A', 2, 'assemble', 10, ['demo-eq-2']),
      route('demo-b', 'DEMO-B', 1, 'cut', 12, ['demo-eq-1', 'demo-eq-2']),
      route('demo-c', 'DEMO-C', 1, 'assemble', 20, ['demo-eq-2']),
    ],
    'item_bom': [
      {'parent_item_id': 'demo-c', 'child_item_id': 'demo-b', 'quantity': 1},
    ],
    'item_supplier': [],
    'open_order': [
      order(1, 'demo-a', 1, 5),
      order(2, 'demo-b', 1, 8),
      order(3, 'demo-c', 1, 10),
      order(4, 'demo-a', 3, 14),
    ],
    'plan': [],
    'wip': [],
    'supply': [],
    'calibration': {'task': [], 'supplier': [], 'arrival': [], 'cancel': [], 'equipment': []},
  };
}
