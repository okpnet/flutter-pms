import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_pdf/markdown_pdf.dart' show loadBundledPdfFonts;
import 'package:report_template/report_template.dart';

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
