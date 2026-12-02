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
  'report.title': ('プレビューと印刷', 'Preview and print'),
  'report.list': ('帳票', 'Reports'),
  'report.empty': ('出力できる帳票がありません。', 'No reports available.'),
  'report.language': ('帳票の言語', 'Report language'),
  'report.page_of': ('{page} / {pages} ページ', 'Page {page} / {pages}'),
  'report.standard': ('標準', 'Default'),
  'report.bundled': ('同梱', 'Built-in'),
  'report.screen': ('画面: {path}', 'Screen: {path}'),
  'report.set_standard': ('この画面の標準にする', 'Make default'),
  'report.set_standard_tooltip': (
    'この画面の標準のレポートにします(管理者だけ)',
    'Makes this the default report for the screen (admins only)',
  ),
  'report.start_page': ('開始ページ番号', 'Start page no.'),
  'report.export': ('PDF を書き出す', 'Export PDF'),
  'report.export_keys': ('キーを書き出す', 'Export keys'),
  'report.export_keys_tooltip': (
    '帳票に差し込めるキー(変数名)と確認用のデータを書き出す。帳票作成アプリで取り込み、キーを選んで割り当てる',
    'Export the data keys (variable names) and sample data. Import them in the report designer and assign keys',
  ),
  'report.reload': ('再読み込み', 'Reload'),
  'report.zoom': ('拡大(幅に合わせた大きさに対する割合)', 'Zoom (relative to fit-to-width)'),
  'report.select': ('左の一覧から帳票を選んでください。', 'Select a report from the list.'),
  'report.loading': ('読み込み中…', 'Loading…'),
  'print.settings': ('印刷', 'Printing'),
  'print.refresh': ('プリンタの一覧を読み直す', 'Reload printers'),
  'print.direct_note': (
    'ダイレクト印刷のプリンタは、この指定 > 帳票の共通部の指定 > 既定のプリンタ の順で決まります。',
    'Direct printing uses: this setting > the printer in the report > the default printer.',
  ),
  'print.app_printer': ('プリンタの指定(アプリ)', 'Printer (app setting)'),
  'print.not_specified': ('指定なし', 'Not specified'),
  'print.report_printer': ('帳票の指定: {name}', 'Report setting: {name}'),
  'print.default_printer': ('既定のプリンタ: {name}', 'Default printer: {name}'),
  'print.none': ('なし', 'none'),
  'print.preview': ('印刷プレビュー', 'Print preview'),
  'print.preview_close': ('プレビューを閉じる', 'Close preview'),
  'print.print': ('印刷', 'Print'),
  'print.direct': ('ダイレクト印刷', 'Direct print'),
  'print.direct_tooltip': (
    'プレビューを出さずに、決まったプリンタへ送ります',
    'Sends to the resolved printer without a preview',
  ),
  'print.source.app': ('アプリの指定', 'app setting'),
  'print.source.report': ('帳票の指定', 'report setting'),
  'print.source.defaultPrinter': ('既定のプリンタ', 'default printer'),
  'notice.standardChanged': ('標準のレポートを切り替えました', 'Default report changed'),
  'notice.standardFailed': ('標準を切り替えられませんでした', 'Could not change the default'),
  'notice.exported': ('PDF を書き出しました', 'PDF exported'),
  'notice.keysExported': ('キーを書き出しました', 'Keys exported'),
  'notice.keysExportFailed': ('キーを書き出せませんでした', 'Could not export the keys'),
  'notice.badRows': ('読めない明細の行を読み飛ばしました(件数)', 'Skipped unreadable detail rows (count)'),
  'notice.printed': ('印刷しました', 'Printed'),
  'notice.printFailed': ('印刷できませんでした', 'Could not print'),
  'notice.directPrinted': ('ダイレクト印刷を送りました', 'Sent to the printer'),
  'notice.directPrintFailed': ('ダイレクト印刷できませんでした', 'Direct printing failed'),
  'notice.printerNotFound': ('指定のプリンタが見つかりません', 'The specified printer was not found'),
  'notice.noPrinter': (
    '指定のプリンタも既定のプリンタもありません(印刷していません)',
    'No specified or default printer (nothing was printed)',
  ),
  'notice.exportFailed': ('PDF を書き出せませんでした', 'Could not export PDF'),
  'notice.loadFailed': ('帳票を読み込めませんでした', 'Could not load the report'),
};
