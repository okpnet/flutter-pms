import 'package:graphql/client.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report_model/report_model.dart';

import 'report_master.dart';

/// レポートマスタの窓口の GraphQL 版(DB の `v_report_for_screen` と `report_set_default`)。
///
/// 一覧は、画面(アクセスパス `usecase_path`)で絞った行(削除していないもの)。帳票の定義(JSON)のファイルの実体は
/// PocketBase にあり、DB(`trans_file`)は名前・種類だけを持つ。読み込みは [readFile](ファイルの ID → 内容の文字。無いとき null)で
/// 受け、PocketBase の知識はアプリ(`pms_app`)が持つ。標準にするのは管理者だけ(DB の関数が止める。担当者は JWT から)。
///
/// 失敗は例外(GraphQL の例外・[StateError])で返す。
///
/// パターン: Adapter(生成されたモデルと、画面の [IReportMasterGateway] を変換する)
class GraphqlReportMasterGateway implements IReportMasterGateway {
  GraphqlReportMasterGateway({
    required this.client,
    required this.readFile,
    this.languageCode = 'ja',
  });

  final GraphQLClient client;
  final Future<String?> Function(String fileId) readFile;

  /// 名前を読む言語(言語コード。既定 ja)。ID は最初の 1 回だけ引く。
  final String languageCode;
  Future<String>? _languageId;

  Future<String> _loadLanguageId() async {
    final result = await client.query(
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
      if ('${n['code']}'.toLowerCase() == languageCode.toLowerCase()) {
        return n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード $languageCode が見つかりません');
  }

  @override
  Future<List<ReportMasterEntry>> listForScreen(String accessPath) async {
    final result = await client.query$ReportForScreenPageRead(
      Options$Query$ReportForScreenPageRead(
        variables: Variables$Query$ReportForScreenPageRead(
          first: 1000,
          offset: 0,
          languageCodeId: await (_languageId ??= _loadLanguageId()),
          filter: Input$VReportForScreenFilter(
            usecasePath: Input$StringFilter(equalTo: accessPath),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        result.parsedData?.allVReportForScreens?.nodes ??
        const <Query$ReportForScreenPageRead$allVReportForScreens$nodes?>[];
    return [
      for (final n in nodes)
        if (n != null) _entry(n, accessPath),
    ];
  }

  ReportMasterEntry _entry(
    Query$ReportForScreenPageRead$allVReportForScreens$nodes n,
    String accessPath,
  ) => ReportMasterEntry(
    id: n.mstrReportId,
    code: n.code ?? '',
    name: LocalizedValues.fromDictionary(
      n.labels?.sharedDictionaryBySharedDictionaryNameId,
    ),
    isDefault: n.isDefault ?? false,
    accessPath: n.usecasePath ?? accessPath,
    revision: n.revision ?? 1,
    isRecord: n.isRecord ?? false,
    fileId: n.hasFile == true ? (n.transFileId ?? '') : '',
    fileName: n.fileName ?? '',
    fileMediaType: n.fileMediaType ?? '',
  );

  @override
  Future<String> loadTemplateJson(ReportMasterEntry entry) async {
    if (!entry.hasFile) {
      throw StateError('帳票の定義のファイルがありません: ${entry.code}');
    }
    final text = await readFile(entry.fileId);
    if (text == null) {
      throw StateError('帳票の定義のファイルが見つかりません: ${entry.code}');
    }
    return text;
  }

  @override
  Future<void> setDefault(String reportId) async {
    final result = await client.mutate$ReportSetDefaultPageCall(
      Options$Mutation$ReportSetDefaultPageCall(
        variables: Variables$Mutation$ReportSetDefaultPageCall(
          pReportId: reportId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}
