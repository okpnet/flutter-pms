import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:localized_values/localized_values.dart';
import 'package:markdown_pdf/markdown_pdf.dart' show loadBundledPdfFonts;
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:theme_lib/theme_lib.dart' show ThemeBuilder, openDesignTheme;

import 'app/designer_labels.dart';
import 'io/report_files.dart';
import 'view/designer_screen.dart';
import 'view_model/designer_view_model.dart';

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

class ReportDesignerApp extends StatelessWidget {
  const ReportDesignerApp({super.key, required this.labels, required this.viewModel});

  final LabelCatalog labels;
  final DesignerViewModel Function() viewModel;

  @override
  Widget build(BuildContext context) => ViewModelScope<DesignerViewModel>(
    create: viewModel,
    child: Builder(
      builder: (context) {
        final vm = ViewModelScope.of<DesignerViewModel>(context, listen: false);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: labels.resolve('app.title', 'ja'),
          theme: ThemeBuilder.build(openDesignTheme, Brightness.light),
          darkTheme: ThemeBuilder.build(openDesignTheme, Brightness.dark),
          builder: (context, child) => ListenableBuilder(
            listenable: vm,
            builder: (context, _) => LabelScope(
              catalog: labels,
              language: vm.uiLanguage,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: const Scaffold(body: DesignerScreen()),
        );
      },
    ),
  );
}
