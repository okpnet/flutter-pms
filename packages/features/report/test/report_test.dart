import 'dart:io';
import 'dart:typed_data';

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:go_router/go_router.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report_template/report_template.dart';

class _Saver implements IReportPdfSaver {
  final saved = <String, Uint8List>{};
  String? next = 'C:/out/x.pdf';

  @override
  Future<String?> save({required String fileName, required Uint8List bytes}) async {
    saved[fileName] = bytes;
    return next;
  }
}

class _BrokenSource implements IReportSource {
  @override
  Future<List<ReportSummary>> list() async => throw StateError('接続できない');

  @override
  Future<ReportBundle> load(String id) async => throw StateError('なし');
}

Future<ReportFonts> _fonts() async {
  Uint8List read(String n) =>
      File('../../foundation/markdown_pdf/assets/fonts/$n').readAsBytesSync();
  return ReportFonts(
    regular: read('BIZUDPMincho-Regular.ttf'),
    bold: read('BIZUDPMincho-Bold.ttf'),
  );
}

ReportPrintViewModel _vm(_Saver saver, {IReportSource? source, String language = 'ja'}) =>
    ReportPrintViewModel(
      source: source ?? const BundledReportSource(),
      saver: saver,
      loadFonts: _fonts,
      language: language,
    )..now = DateTime(2026, 12, 1);

void main() {
  group('ViewModel', () {
    test('一覧を読んで先頭の帳票を開く。選ぶとページが戻る。言語・ページの切り替え', () async {
      final vm = _vm(_Saver());
      addTearDown(vm.dispose);
      await vm.reload();
      expect(vm.reports.map((r) => r.id), ['sample_invoice', 'sample_barcode']);
      expect(vm.selectedId, 'sample_invoice');
      expect(vm.resolver!.label('invoice.title'), '請求書');
      vm.setLanguage('en');
      expect(vm.resolver!.label('invoice.title'), 'Invoice');
      await vm.select('sample_barcode');
      expect(vm.selectedId, 'sample_barcode');
      expect(vm.page, 1);
      expect(vm.languages, containsAll(['ja', 'en']));
      vm.setPage(9);
      expect(vm.page, 1, reason: 'ページは範囲に収まる');
    });

    test('PDF を書き出す(帳票の名前・言語・データを反映)。取り消しは何も通知しない', () async {
      final saver = _Saver();
      final vm = _vm(saver);
      addTearDown(vm.dispose);
      await vm.reload();
      await vm.exportPdf();
      expect(vm.notice, ReportNotice.exported);
      expect(String.fromCharCodes(saver.saved['sample_invoice.pdf']!.take(5)), '%PDF-');
      vm.clearNotice();
      saver.next = null;
      await vm.exportPdf();
      expect(vm.notice, isNull);
    });

    test('失敗は通知にする(取得元・フォント・保存)', () async {
      final broken = _vm(_Saver(), source: _BrokenSource());
      addTearDown(broken.dispose);
      await broken.reload();
      expect(broken.notice, ReportNotice.loadFailed);
      final noFont = ReportPrintViewModel(
        source: const BundledReportSource(),
        saver: _Saver(),
        loadFonts: () async => throw StateError('no font'),
      );
      addTearDown(noFont.dispose);
      await noFont.reload();
      await noFont.exportPdf();
      expect(noFont.notice, ReportNotice.exportFailed);
      final missing = _vm(_Saver());
      addTearDown(missing.dispose);
      await missing.select('nothing');
      expect(missing.notice, ReportNotice.loadFailed);
    });
  });

  group('組み込み', () {
    const module = ReportModule();

    test('遷移先・パス・ルート(契約の遷移先から、画面のパスへ)', () {
      expect(module.locationOf(reportDestination), '/report');
      expect(reportAccessPath, '/report');
      expect(module.routes.single, isA<GoRoute>());
    });

    testWidgets('メニューの項目を、使用言語で出す', (tester) async {
      late WidgetRef ref;
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, r, _) {
              ref = r;
              container = ProviderScope.containerOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      var e = module.menuEntries(ref).single;
      expect((e.groupId, e.groupLabel, e.label), ('report', '帳票', '帳票の出力'));
      container.read(localeProvider.notifier).set(const Locale('en'));
      e = module.menuEntries(ref).single;
      expect((e.groupLabel, e.label), ('Reports', 'Report output'));
    });

    testWidgets('画面: 帳票を選んでプレビューし、言語を変え、PDF を書き出す。使用言語に従う', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1600, 1000);
      addTearDown(tester.view.reset);
      final saver = _Saver();
      final container = ProviderContainer(
        overrides: [
          reportPdfSaverProvider.overrideWithValue(saver),
          reportFontsProvider.overrideWithValue(_fonts),
        ],
      );
      addTearDown(container.dispose);
      final router = GoRouter(routes: module.routes, initialLocation: '/report');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            // アプリの枠(Scaffold)の代わり
            builder: (context, child) => Scaffold(body: child),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('帳票の出力'), findsOneWidget);
      expect(find.text('請求書(見本)'), findsOneWidget);
      expect(find.text('株式会社サンプル'), findsOneWidget);
      // 見本のバーコードの票に切り替える(バーコードのデータと文字)
      await tester.tap(find.byKey(const ValueKey('report-sample_barcode')));
      await tester.pumpAndSettle();
      expect(find.text('WP0001234'), findsNWidgets(2));
      expect(find.text('作業指示書のバーコード'), findsOneWidget);
      // 帳票の言語は、画面の言語とは別に変えられる
      await tester.tap(find.byKey(const ValueKey('report-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('en').last);
      await tester.pumpAndSettle();
      expect(find.text('Work order barcodes'), findsOneWidget);
      expect(find.text('帳票の出力'), findsOneWidget, reason: '画面の言語は日本語のまま');
      // 書き出し
      await tester.runAsync(() async {
        await tester.tap(find.text('PDF を書き出す'));
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pump();
      expect(saver.saved.keys, ['sample_barcode.pdf']);
      expect(find.textContaining('PDF を書き出しました'), findsOneWidget);
      // 使用言語を変えると、画面の文字が変わる
      container.read(localeProvider.notifier).set(const Locale('en'));
      await tester.pumpAndSettle();
      expect(find.text('Report output'), findsOneWidget);
      expect(find.text('Export PDF'), findsOneWidget);
    });
  });
}
