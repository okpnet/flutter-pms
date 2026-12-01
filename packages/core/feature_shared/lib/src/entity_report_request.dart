import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 台帳の帳票の列(画面に出している項目)。
class EntityReportColumn {
  const EntityReportColumn({
    required this.key,
    required this.label,
    this.numeric = false,
  });

  /// 行の値のキー(実体の項目のキー)。
  final String key;

  /// 見出しの文字(画面と同じ表示名)。
  final String label;

  /// 数値の列か(右寄せにする)。
  final bool numeric;
}

/// レコードレポート(1 件を出す帳票)の子の表(所有する子の台帳・明細)。
class EntityReportChild {
  const EntityReportChild({
    required this.key,
    required this.title,
    required this.columns,
    required this.loadRows,
  });

  /// 子の実体のキー。帳票の共通値の中の配列のキーになる(表の `rowsBinding`)。
  final String key;
  final String title;
  final List<EntityReportColumn> columns;
  final Future<List<Map<String, Object?>>> Function() loadRows;
}

/// 台帳(実体の一覧 = リストレポート)・1 件(= レコードレポート。子を含む)を帳票にするための要求。台帳の画面が作り、
/// 帳票の出力の機能が受け取る(機能同士は直接依存しない。受け渡しは [entityReportRequestsProvider])。
///
/// [accessPath] は台帳のアクセスパス(`/e/<実体のキー>`。レポートマスタの画面)。[loadRows] は、表示値にした行
/// (参照は表示名・真偽は はい/いいえ・ファイルは名前)を返す。リストレポートは台帳の行すべて(帳票側が 1 行ずつ流す)、
/// レコードレポート([record])は選んだ 1 行だけ。レコードレポートの子は [children]。
class EntityReportRequest {
  const EntityReportRequest({
    required this.accessPath,
    required this.title,
    required this.columns,
    required this.loadRows,
    this.record = false,
    this.children = const [],
  });

  final String accessPath;
  final String title;
  final List<EntityReportColumn> columns;
  final Future<List<Map<String, Object?>>> Function() loadRows;

  /// レコードレポート(1 件)か。false はリストレポート(一覧)。
  final bool record;
  final List<EntityReportChild> children;

  /// 要求の登録簿のキー(画面と種類ごと)。
  String get storeKey => entityReportStoreKey(accessPath, record: record);
}

/// 要求・利用者の選択の記憶のキー(画面と種類ごと。レコードレポートは `#record` を付ける)。
String entityReportStoreKey(String accessPath, {bool record = false}) =>
    record ? '$accessPath#record' : accessPath;

/// 台帳・1 件から出す帳票の要求(画面と種類のキー → 要求。[entityReportStoreKey])。台帳の「帳票」ボタンが入れ、帳票の出力の画面が読む。
final entityReportRequestsProvider =
    NotifierProvider<EntityReportRequestsNotifier, Map<String, EntityReportRequest>>(
      EntityReportRequestsNotifier.new,
    );

class EntityReportRequestsNotifier extends Notifier<Map<String, EntityReportRequest>> {
  @override
  Map<String, EntityReportRequest> build() => const {};

  void put(EntityReportRequest request) =>
      state = {...state, request.storeKey: request};
}

/// 台帳に「帳票」ボタンを出すか。既定は false。帳票の出力の機能を組み込むアプリが true にする。
final entityReportEnabledProvider = Provider<bool>((ref) => false);
