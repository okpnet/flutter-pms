import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// 帳票のファイルの出し入れ(選択・読み書き・外部アプリで開く)の窓口。ViewModel はこの型だけを知る
/// (テストでは代役に差し替える)。パターン: Facade / Gateway。
abstract interface class ReportFiles {
  /// 開くファイルを選ぶ(取り消しは null)。
  Future<String?> pickOpen({List<String> extensions = const ['json']});

  /// 保存先を選んで、文字を書く。書いたパスを返す(取り消しは null)。
  Future<String?> saveTextAs({required String suggestedName, required String text});

  /// 保存先を選んで、バイト列を書く。書いたパスを返す(取り消しは null)。
  Future<String?> saveBytesAs({
    required String suggestedName,
    required Uint8List bytes,
  });

  Future<String> readText(String path);

  /// 決まったパスへ書く(上書き保存)。
  Future<void> writeText(String path, String text);

  /// 既定のアプリで開く(PDF の確認)。
  Future<void> openExternal(String path);
}

/// 本番の実装(`file_picker` と `dart:io`)。
class LocalReportFiles implements ReportFiles {
  const LocalReportFiles();

  @override
  Future<String?> pickOpen({List<String> extensions = const ['json']}) async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    return f?.path;
  }

  @override
  Future<String?> saveTextAs({
    required String suggestedName,
    required String text,
  }) async {
    final uri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: Uint8List.fromList(utf8.encode(text)),
    );
    return uri?.toFilePath();
  }

  @override
  Future<String?> saveBytesAs({
    required String suggestedName,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: bytes,
    );
    return uri?.toFilePath();
  }

  @override
  Future<String> readText(String path) => File(path).readAsString();

  @override
  Future<void> writeText(String path, String text) =>
      File(path).writeAsString(text);

  @override
  Future<void> openExternal(String path) async {
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', path]);
    }
  }
}
