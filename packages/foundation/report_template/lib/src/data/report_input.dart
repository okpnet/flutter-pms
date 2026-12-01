import 'dart:convert';

/// 帳票へ流し込むデータ。**共通値**(JSON の `Map`。ヘッダー部・フッター部・データ部の固定の値)と、
/// **明細**(データ部の表の行)で構成する。
///
/// 明細の渡し方は 3 つ(どれか 1 つ。優先は [jsonLines] → [rows] → 共通値の中の配列):
/// - [jsonLines]: **テキストのストリーム**(JSON Lines。1 行 = 1 件の JSON)。大容量の明細向け。巨大な JSON 全体を
///   メモリに載せず、1 行ずつ読んで、表の列の文字にして持つ(読んだ行の `Map` は捨てる)。チャンクの切れ目は任意(行は自動でつなぐ)。
/// - [rows]: メモリ上の行の一覧(小さいデータ)。
/// - 共通値の中の配列: 表の `rowsBinding` のパス(`items` など)。
///
/// 読めない行(JSON でない)は、読み飛ばして行番号を記録する(`ReportResolver.badLines`)。印刷を止めない。
class ReportInput {
  const ReportInput({this.common = const {}, this.rows, this.jsonLines});

  /// バイト列のストリーム(ファイル・ネットワーク)から作る。UTF-8 として読む。
  factory ReportInput.jsonLinesBytes(
    Stream<List<int>> bytes, {
    Map<String, Object?> common = const {},
  }) => ReportInput(
    common: common,
    jsonLines: bytes.transform(utf8.decoder),
  );

  /// 共通値(JSON の `Map`)。
  final Map<String, Object?> common;

  /// 明細(メモリ上)。
  final List<Object?>? rows;

  /// 明細(テキストのストリーム。JSON Lines)。
  final Stream<String>? jsonLines;
}
