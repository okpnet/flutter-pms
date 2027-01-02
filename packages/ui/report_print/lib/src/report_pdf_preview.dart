import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:loadux_lib/loadux_lib.dart';
import 'package:printing/printing.dart';

/// 印刷プレビュー(PDF のページ表示・印刷のボタン)。`printing` の `PdfPreview` を使う。
///
/// 用紙・向きの変更は、帳票の定義が決めるので無効にしてある。印刷のボタンは、システムの印刷ダイアログを開く。
class ReportPdfPreview extends StatelessWidget {
  const ReportPdfPreview({
    super.key,
    required this.pdf,
    this.documentName = 'Document',
    this.canDebug = false,
  });

  final Uint8List pdf;

  /// 印刷ジョブの名前(スプーラーに出る)。
  final String documentName;
  final bool canDebug;

  @override
  Widget build(BuildContext context) => PdfPreview(
    build: (_) async => pdf,
    pdfFileName: '$documentName.pdf',
    canChangePageFormat: false,
    canChangeOrientation: false,
    canDebug: canDebug,
    allowSharing: false,
    loadingWidget: const LoadingIndicator.centered(),
  );
}
