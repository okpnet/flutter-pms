import 'dart:convert';

import 'package:localized_values/localized_values.dart';
import 'package:report_template/report_template.dart';

import '../report_source.dart';

/// 画面(アクセスパス)に属するレポートマスタの 1 件(DB の `v_report_for_screen` の 1 行)。
class ReportMasterEntry {
  const ReportMasterEntry({
    required this.id,
    required this.code,
    required this.name,
    required this.isDefault,
    required this.accessPath,
    this.revision = 1,
    this.isRecord = false,
    this.fileId = '',
    this.fileName = '',
    this.fileMediaType = '',
  });

  /// `mstr_report_id`。
  final String id;
  final String code;

  /// 名前(言語別)。
  final LocalizedValues name;

  /// その画面の標準か(画面ごとに 1 件まで)。
  final bool isDefault;
  final String accessPath;
  final int revision;

  /// レコードレポート(1 件を出す。子を含む)か。false はリストレポート(一覧)。標準は画面と種類ごとに 1 件。
  final bool isRecord;

  /// 帳票の定義(JSON)のファイル(`trans_file`。実体は PocketBase)。無いときは空。
  final String fileId;
  final String fileName;
  final String fileMediaType;

  bool get hasFile => fileId.isNotEmpty;

  ReportMasterEntry copyWith({bool? isDefault}) => ReportMasterEntry(
    id: id,
    code: code,
    name: name,
    isDefault: isDefault ?? this.isDefault,
    accessPath: accessPath,
    revision: revision,
    isRecord: isRecord,
    fileId: fileId,
    fileName: fileName,
    fileMediaType: fileMediaType,
  );
}

/// レポートマスタの窓口(DB・PocketBase)。`report` の画面・取得元はこの型だけを知る。
/// 本番の実装(GraphQL + PocketBase)は、アプリが Provider で差し込む。
///
/// パターン: Gateway。
abstract interface class IReportMasterGateway {
  /// 画面(アクセスパス)のレポートの一覧(削除していないもの。標準を含む)。
  Future<List<ReportMasterEntry>> listForScreen(String accessPath);

  /// 帳票の定義(JSON の文字列)を読む。ファイルが無い・読めないときは [StateError]。
  Future<String> loadTemplateJson(ReportMasterEntry entry);

  /// 画面の標準にする(同じ画面のいまの標準を外す。管理者だけ。DB 関数 `report_set_default`)。
  Future<void> setDefault(String reportId);
}

/// メモリ上の窓口(テスト・example・DB に接続しないとき)。
class InMemoryReportMasterGateway implements IReportMasterGateway {
  InMemoryReportMasterGateway({
    List<ReportMasterEntry> entries = const [],
    Map<String, String> templates = const {},
  }) : _entries = [...entries],
       _templates = {...templates};

  final List<ReportMasterEntry> _entries;
  final Map<String, String> _templates;

  /// 標準を切り替えた回数(テスト用)。
  int setDefaultCalls = 0;

  @override
  Future<List<ReportMasterEntry>> listForScreen(String accessPath) async => [
    for (final e in _entries)
      if (e.accessPath == accessPath) e,
  ];

  @override
  Future<String> loadTemplateJson(ReportMasterEntry entry) async {
    final t = _templates[entry.id];
    if (t == null) throw StateError('帳票の定義のファイルがありません: ${entry.code}');
    return t;
  }

  @override
  Future<void> setDefault(String reportId) async {
    setDefaultCalls++;
    final i = _entries.indexWhere((e) => e.id == reportId);
    if (i < 0) throw StateError('レポートが見つかりません: $reportId');
    final path = _entries[i].accessPath;
    for (var k = 0; k < _entries.length; k++) {
      if (_entries[k].accessPath != path) continue;
      _entries[k] = _entries[k].copyWith(isDefault: k == i);
    }
  }
}

/// 同梱の標準(DB に標準が無い画面のために、コードで持つ帳票)。
class BundledReportDefinition {
  const BundledReportDefinition({
    required this.id,
    required this.name,
    required this.template,
  });

  final String id;
  final LocalizedValues name;
  final ReportTemplate template;
}

/// 画面ごとのデータの提供元(画面の検索結果 → 帳票の共通値 + 明細)の窓口。契約は `report_api.dart`。
typedef ReportInputBuilder =
    Future<ReportInput> Function(ReportTemplate template, Map<String, String> params);

/// 画面ごとのデータのキー(帳票に差し込める変数名)と確認用のデータの窓口。契約は `report_api.dart`。
typedef ReportCatalogBuilder =
    Future<DataKeyCatalog> Function(ReportTemplate template, Map<String, String> params);

/// 1 つの画面(アクセスパス)のレポートの取得元。**DB の標準 > 同梱の標準**、使えるレポートの一覧を返す。
///
/// 一覧: DB のレポート(標準を先頭)+ 同梱の標準(DB に標準が無いとき、これが標準になる)。
/// 帳票のデータは、画面が提供する [inputBuilder] で作る(無いときは、帳票の確認用のデータ)。
/// 一覧の id は、DB のレポートが `db:<mstr_report_id>`、同梱が `bundled:<id>`。
class MasterReportSource implements IReportSource {
  MasterReportSource({
    required this.accessPath,
    required this.gateway,
    this.bundled,
    this.inputBuilder,
    this.catalogBuilder,
    this.params = const {},
    this.record = false,
  });

  final String accessPath;
  final IReportMasterGateway gateway;
  final BundledReportDefinition? bundled;
  final ReportInputBuilder? inputBuilder;
  final ReportCatalogBuilder? catalogBuilder;
  final Map<String, String> params;

  /// レコードレポート(1 件)の取得元か。false はリストレポート(一覧)。DB の一覧は、この種類のものだけを出す。
  final bool record;

  static const dbPrefix = 'db:';
  static const bundledPrefix = 'bundled:';

  Future<List<ReportMasterEntry>> _entries() async {
    final list = [
      for (final e in await gateway.listForScreen(accessPath))
        if (e.isRecord == record) e,
    ];
    // 標準を先頭、そのあとはコード順
    return [...list]..sort((a, b) {
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
      return a.code.compareTo(b.code);
    });
  }

  @override
  Future<List<ReportSummary>> list() async {
    final entries = await _entries();
    final hasDbStandard = entries.any((e) => e.isDefault);
    return [
      for (final e in entries)
        ReportSummary(
          id: '$dbPrefix${e.id}',
          name: e.name,
          isStandard: e.isDefault,
          revision: e.revision,
        ),
      if (bundled != null)
        ReportSummary(
          id: '$bundledPrefix${bundled!.id}',
          name: bundled!.name,
          isStandard: !hasDbStandard,
          isBundled: true,
        ),
    ];
  }

  @override
  Future<ReportBundle> load(String id) async {
    final ReportTemplate template;
    if (id.startsWith(bundledPrefix)) {
      final b = bundled;
      if (b == null || '$bundledPrefix${b.id}' != id) {
        throw StateError('帳票が見つかりません: $id');
      }
      template = b.template;
    } else if (id.startsWith(dbPrefix)) {
      final rid = id.substring(dbPrefix.length);
      final entry = (await _entries()).where((e) => e.id == rid).firstOrNull;
      if (entry == null) throw StateError('帳票が見つかりません: $id');
      try {
        final json = jsonDecode(await gateway.loadTemplateJson(entry));
        if (json is! Map) throw const FormatException('object');
        template = ReportTemplate.fromJson(Map<String, Object?>.from(json));
      } on FormatException {
        throw StateError('帳票の定義(JSON)として読めません: ${entry.code}');
      }
    } else {
      throw StateError('帳票が見つかりません: $id');
    }
    final builder = inputBuilder;
    final input = builder == null
        ? ReportInput(common: template.sampleData)
        : await builder(template, params);
    final catalog = catalogBuilder;
    return ReportBundle(
      template: template,
      input: input,
      catalog: catalog == null ? null : await catalog(template, params),
    );
  }
}
