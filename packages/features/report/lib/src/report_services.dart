import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_pdf/markdown_pdf.dart' show loadBundledPdfFonts;
import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';
import 'package:settings_keeper/settings_keeper.dart';

import 'report_source.dart';

/// 帳票の取得元。既定は組み込みの見本。アプリが、本物の取得元(DB・ファイルなど)に差し替える。
final reportSourceProvider = Provider<IReportSource>(
  (ref) => const BundledReportSource(),
);

/// PDF の保存先を選んで書く窓口。既定は OS のダイアログ。テスト・example で差し替える。
abstract interface class IReportPdfSaver {
  /// 保存先を選んで書き、書いたパスを返す(取り消しは null)。
  Future<String?> save({required String fileName, required Uint8List bytes});
}

class FilePickerReportPdfSaver implements IReportPdfSaver {
  const FilePickerReportPdfSaver();

  @override
  Future<String?> save({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(fileName: fileName, bytes: bytes);
    return uri?.toFilePath();
  }
}

final reportPdfSaverProvider = Provider<IReportPdfSaver>(
  (ref) => const FilePickerReportPdfSaver(),
);

/// PDF に埋め込むフォントを読む関数。既定は `markdown_pdf` 同梱の日本語フォント(1 回読んで使い回す)。
final reportFontsProvider = Provider<Future<ReportFonts> Function()>((ref) {
  Future<ReportFonts>? cached;
  return () => cached ??= loadBundledPdfFonts().then(
    (f) => ReportFonts(regular: f.regular, bold: f.bold),
  );
});

/// 印刷の窓口(印刷ダイアログ・ダイレクト印刷・プリンタの一覧)。既定は `printing` ライブラリ。テストで差し替える。
final reportPrinterProvider = Provider<IReportPrinter>(
  (ref) => const PrintingReportPrinter(),
);

/// 印刷プレビューの画面の作り方。既定は `printing` の `PdfPreview`。テストで差し替える(プラグインを使わない)。
typedef ReportPreviewBuilder =
    Widget Function(BuildContext context, Uint8List pdf, String documentName);

final reportPreviewBuilderProvider = Provider<ReportPreviewBuilder>(
  (ref) => (context, pdf, name) =>
      ReportPdfPreview(pdf: pdf, documentName: name),
);

/// **アプリが指定するダイレクト印刷のプリンタ**の名前(空は指定なし)。
///
/// ダイレクト印刷のプリンタは、アプリの指定 > 帳票の共通部の指定 > 既定のプリンタ の順で決まる([PrinterResolver])。
/// 値は端末のローカル設定として保存・復元する([ReportSettingsOriginator])。`pms_app`・`pms_app_example` は、
/// 起動時に復元して保存を始め、帳票の画面で選べる。コードから指定するときは、`ProviderScope` の上書き
/// (`reportAppPrinterProvider.overrideWith(...)`)または `notifier.set(...)`。
final reportAppPrinterProvider = NotifierProvider<ReportAppPrinterNotifier, String>(
  ReportAppPrinterNotifier.new,
);

class ReportAppPrinterNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String name) => state = name.trim();
}

/// ダイレクト印刷の指定を、保存・復元する持ち主(`settings_keeper`)。保存先は知らない(アプリが選ぶ)。
class ReportSettingsOriginator implements SettingsOriginator {
  ReportSettingsOriginator(this._ref);

  final Ref _ref;

  static const key = 'report_settings';
  static const version = 1;

  @override
  String get settingsKey => key;

  @override
  SettingsMemento createMemento() => SettingsMemento(
    key: key,
    version: version,
    values: {'appPrinter': _ref.read(reportAppPrinterProvider)},
  );

  @override
  void restoreFrom(SettingsMemento memento) {
    final name = memento.values['appPrinter'];
    _ref
        .read(reportAppPrinterProvider.notifier)
        .set(name is String ? name : '');
  }
}

final reportSettingsOriginatorProvider = Provider<ReportSettingsOriginator>(
  ReportSettingsOriginator.new,
);

/// 帳票の設定が変わるたびに保存する。アプリが起動時に一度読む(復元の後に読むこと)。
final reportSettingsAutoSaveProvider = Provider<void>((ref) {
  final keeper = ref.watch(settingsKeeperProvider);
  final originator = ref.watch(reportSettingsOriginatorProvider);
  ref.listen(reportAppPrinterProvider, (_, _) => keeper.save(originator));
});
