/// 帳票の出力の契約(遷移先・データの提供元)。他の機能・アプリはこちらだけを読み込む。実装(画面・Provider)は `report.dart` 側。
///
/// **画面から帳票を出す流れ**: ① 各画面(機能)が、自分のアクセスパスのデータの提供元([IReportDataProvider])を、
/// [reportDataProviderRegistryProvider] に登録する(機能の `registerHandlers` など、起動時)。② 画面の「帳票」の操作が、
/// [reportDestinationFor] の遷移先を開く(画面のアクセスパス・検索条件・使うレポートを渡す)。③ 帳票の出力の画面が、
/// その画面の標準のレポート(と使えるレポート)を引き、提供元のデータを差して、プレビュー・印刷する。
library;

import 'package:feature_shared/feature_shared.dart' show ScreenFeatureDestination;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:report_template/report_template.dart' show DataKeyCatalog, ReportInput, ReportTemplate;

/// 帳票の出力の画面へ(画面を指定しない。組み込みの見本の一覧)。
const ScreenFeatureDestination reportDestination = ScreenFeatureDestination(
  'report',
);

/// 帳票の出力の画面のパス(アクセスパス)。
const String reportAccessPath = '/report';

/// レポートの種類を、遷移先の条件(クエリ)に載せるキーと、レコードレポートの値(`kind=record`。無いときはリストレポート)。
const String reportKindQuery = 'kind';
const String reportKindRecord = 'record';

/// 開いた直後に行う操作を、遷移先の条件(クエリ)に載せるキーと、印刷の値(`action=print`。標準の帳票を印刷ダイアログで出す)。
const String reportActionQuery = 'action';
const String reportActionPrint = 'print';

/// 検索条件などの引数を、遷移先の条件(クエリ)に載せるときのキーの前置き。
const String reportParamPrefix = 'p.';

/// 画面(アクセスパス)のレポートを出力する遷移先。
///
/// [accessPath] はレポートを引く画面のパス(`/e/order` など。DB の `info_access_path.usecase_path`)。
/// [record] が true のときは、レコードレポート(1 件を出す。子を含む)。標準・使えるレポートは、種類ごとに持つ。
/// [reportId] を渡すと、そのレポート(一覧の id)から始める。[params] は画面の検索条件など(文字の値)で、
/// 提供元([IReportDataProvider])に [ReportDataRequest.params] として渡る。
ScreenFeatureDestination reportDestinationFor(
  String accessPath, {
  String? reportId,
  Map<String, String> params = const {},
  bool record = false,
  bool print = false,
}) => ScreenFeatureDestination(
  'report',
  query: {
    'path': accessPath,
    if (record) reportKindQuery: reportKindRecord,
    if (print) reportActionQuery: reportActionPrint,
    if (reportId != null && reportId.isNotEmpty) 'id': reportId,
    for (final e in params.entries) '$reportParamPrefix${e.key}': e.value,
  },
);

/// データの提供元への要求。
class ReportDataRequest {
  const ReportDataRequest({
    required this.accessPath,
    required this.template,
    this.params = const {},
    this.record = false,
  });

  /// 画面のアクセスパス。
  final String accessPath;

  /// 出力する帳票の定義(提供元が、必要な列・表を知るため)。
  final ReportTemplate template;

  /// 画面の検索条件など([reportDestinationFor] の `params`)。
  final Map<String, String> params;

  /// レコードレポート(1 件)の要求か。
  final bool record;
}

/// 画面ごとの**データの提供元**。画面の検索結果などを、帳票の共通値 + 明細([ReportInput])にして返す。
///
/// 大容量の明細は、`ReportInput.jsonLines`(テキストのストリーム。JSON Lines)で返す
/// (ページ送りで読みながら、1 行ずつ流す)。データの流し方は `report_template` の `doc/contents/data_flow.md`。
abstract interface class IReportDataProvider {
  Future<ReportInput> input(ReportDataRequest request);
}

/// データの提供元が、**帳票に差し込めるキー(画面が渡す変数名)**と確認用のデータを教える窓口(任意。[IReportDataProvider] と一緒に実装する)。
///
/// 帳票を作る人は、このキーの一覧(「利用できるキー」のファイル)を帳票作成アプリへ取り込み、キーを選んで要素・表の列に
/// 割り当てる。帳票の出力の画面の「キーを書き出す」が、このファイルを作る。
abstract interface class IReportDataCatalogProvider {
  Future<DataKeyCatalog> catalog(ReportDataRequest request);
}

/// 画面(アクセスパス)→ データの提供元 の登録簿。機能が、起動時に登録する。レコードレポートの提供元は、キーに `#record` を付ける
/// (`feature_shared` の `entityReportStoreKey(path, record: true)`)。
final reportDataProviderRegistryProvider =
    NotifierProvider<ReportDataProviderRegistry, Map<String, IReportDataProvider>>(
      ReportDataProviderRegistry.new,
    );

class ReportDataProviderRegistry extends Notifier<Map<String, IReportDataProvider>> {
  @override
  Map<String, IReportDataProvider> build() => const {};

  /// 登録する。同じアクセスパスは上書きしない(重複の登録は、すぐに気づけるよう [ArgumentError])。
  void register(String accessPath, IReportDataProvider provider) {
    if (state.containsKey(accessPath)) {
      throw ArgumentError('帳票のデータの提供元が重複しています: $accessPath');
    }
    state = {...state, accessPath: provider};
  }
}
