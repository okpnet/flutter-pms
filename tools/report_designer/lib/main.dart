import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:localized_values/localized_values.dart';
import 'package:markdown_pdf/markdown_pdf.dart' show loadBundledPdfFonts;
import 'package:report_template/report_template.dart';
import 'package:report_designer/report_designer.dart';

/// 帳票作成アプリ。GUI で帳票をデザインし、固定ラベルとデータを差し込んで PDF にする。
///
/// 起動の引数: `--labels=ファイル.json`(画面の固定ラベルを、外から足す・差し替える)、
/// 帳票のファイル(`.json`)を渡すと開く。
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  var labels = designerLabels();
  String? openPath;
  for (final a in args) {
    if (a.startsWith('--labels=')) {
      try {
        final json = jsonDecode(File(a.substring(9)).readAsStringSync());
        if (json is Map) {
          labels = labels.merge(LabelCatalog.fromJson(Map<String, Object?>.from(json)));
        }
      } on Object {
        // 読めないときは、標準のラベルのまま起動する
      }
    } else if (a.endsWith('.json')) {
      openPath = a;
    }
  }
  ReportTemplate? initial;
  if (openPath != null) {
    try {
      final json = jsonDecode(File(openPath).readAsStringSync());
      if (json is Map) initial = ReportTemplate.fromJson(Map<String, Object?>.from(json));
    } on Object {
      initial = null;
    }
  }
  Future<ReportFonts>? fonts;
  Future<ReportFonts> loadFonts() => fonts ??= loadBundledPdfFonts().then(
    (f) => ReportFonts(regular: f.regular, bold: f.bold),
  );
  runApp(
    ReportDesignerApp(
      labels: labels,
      viewModel: () => DesignerViewModel(
        files: const LocalReportFiles(),
        loadFonts: loadFonts,
        initial: initial ?? sampleInvoiceTemplate(),
      ),
    ),
  );
}
