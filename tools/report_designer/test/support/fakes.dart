import 'dart:io';
import 'dart:typed_data';

import 'package:report_designer/io/report_files.dart';
import 'package:report_designer/view_model/designer_view_model.dart';
import 'package:report_template/report_template.dart';

/// ファイルの代役(メモリ上)。
class FakeFiles implements ReportFiles {
  final Map<String, String> texts = {};
  final Map<String, Uint8List> bytes = {};
  final List<String> opened = [];
  String? nextOpen;
  String? nextSave = 'C:/work/report.json';
  String? nextSavePdf = 'C:/work/report.pdf';

  @override
  Future<String?> pickOpen({List<String> extensions = const ['json']}) async => nextOpen;

  @override
  Future<String?> saveTextAs({required String suggestedName, required String text}) async {
    final path = nextSave;
    if (path != null) texts[path] = text;
    return path;
  }

  @override
  Future<String?> saveBytesAs({required String suggestedName, required Uint8List bytes}) async {
    final path = nextSavePdf;
    if (path != null) this.bytes[path] = bytes;
    return path;
  }

  @override
  Future<String> readText(String path) async {
    final t = texts[path];
    if (t == null) throw FileSystemException('not found', path);
    return t;
  }

  @override
  Future<void> writeText(String path, String text) async => texts[path] = text;

  @override
  Future<void> openExternal(String path) async => opened.add(path);
}

/// 同梱のフォント(リポジトリの中の相対パス)。
Future<ReportFonts> testFonts() async {
  Uint8List read(String name) => File(
    '../../packages/foundation/markdown_pdf/assets/fonts/$name',
  ).readAsBytesSync();
  return ReportFonts(
    regular: read('BIZUDPMincho-Regular.ttf'),
    bold: read('BIZUDPMincho-Bold.ttf'),
  );
}

DesignerViewModel makeViewModel(
  FakeFiles files, {
  ReportTemplate? initial,
  Future<ReportFonts> Function()? fonts,
}) => DesignerViewModel(
  files: files,
  loadFonts: fonts ?? testFonts,
  initial: initial ?? sampleInvoiceTemplate(),
);
