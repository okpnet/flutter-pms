import 'package:localized_values/localized_values.dart';

/// 帳票の機能の固定ラベル(日本語・英語)。画面の文字は、すべてキーで引く(`screen_mvvm` の `context.label`)。
/// アプリが、別の言語・別の表現を `LabelCatalog.merge` で足せる。
LabelCatalog reportLabels() => LabelCatalog.fromJson({
  'base': 'ja',
  'labels': {
    for (final e in _texts.entries) e.key: {'ja': e.value.$1, 'en': e.value.$2},
  },
});

const _texts = <String, (String, String)>{
  'report.group': ('帳票', 'Reports'),
  'report.title': ('帳票の出力', 'Report output'),
  'report.list': ('帳票', 'Reports'),
  'report.empty': ('出力できる帳票がありません。', 'No reports available.'),
  'report.language': ('帳票の言語', 'Report language'),
  'report.page_of': ('{page} / {pages} ページ', 'Page {page} / {pages}'),
  'report.export': ('PDF を書き出す', 'Export PDF'),
  'report.reload': ('再読み込み', 'Reload'),
  'report.zoom': ('拡大', 'Zoom'),
  'report.select': ('左の一覧から帳票を選んでください。', 'Select a report from the list.'),
  'report.loading': ('読み込み中…', 'Loading…'),
  'notice.exported': ('PDF を書き出しました', 'PDF exported'),
  'notice.exportFailed': ('PDF を書き出せませんでした', 'Could not export PDF'),
  'notice.loadFailed': ('帳票を読み込めませんでした', 'Could not load the report'),
};
