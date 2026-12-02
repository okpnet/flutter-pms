import 'dart:io';
import 'dart:typed_data';

import 'package:feature_shared/feature_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:go_router/go_router.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';
import 'package:settings_keeper/settings_keeper.dart';

class _Saver implements IReportPdfSaver {
  final saved = <String, Uint8List>{};
  String? next = 'C:/out/x.pdf';

  @override
  Future<String?> save({required String fileName, required Uint8List bytes}) async {
    saved[fileName] = bytes;
    return next;
  }
}

/// 印刷の代役(印刷しない。送った先を記録する)。
class _Printer implements IReportPrinter {
  _Printer(this.printers);

  List<PrinterInfo> printers;
  final dialogs = <String>[];
  final direct = <(String, String)>[]; // (ジョブ名, プリンタ名)
  bool dialogResult = true;
  bool directResult = true;

  @override
  Future<List<PrinterInfo>> listPrinters() async => printers;

  @override
  Future<bool> printWithDialog(Uint8List pdf, {String name = 'Document'}) async {
    dialogs.add(name);
    return dialogResult;
  }

  @override
  Future<bool> directPrint(Uint8List pdf, PrinterInfo printer, {String name = 'Document'}) async {
    direct.add((name, printer.name));
    return directResult;
  }
}

/// 見本の請求書に、即時印刷の設定だけを足した取得元。
class _DirectSource implements IReportSource {
  const _DirectSource(this.direct);

  final bool direct;

  @override
  Future<List<ReportSummary>> list() => const BundledReportSource().list();

  @override
  Future<ReportBundle> load(String id) async {
    final b = await const BundledReportSource().load(id);
    return ReportBundle(template: b.template.copyWith(directPrint: direct), input: b.input, catalog: b.catalog);
  }
}

class _BrokenSource implements IReportSource {
  @override
  Future<List<ReportSummary>> list() async => throw StateError('接続できない');

  @override
  Future<ReportBundle> load(String id) async => throw StateError('なし');
}

/// 共通部にプリンタの指定がある帳票。
class _PrinterSource implements IReportSource {
  const _PrinterSource(this.printerName);

  final String printerName;

  @override
  Future<List<ReportSummary>> list() async =>
      [ReportSummary(id: 'r', name: LocalizedValues({'ja': 'R'}))];

  @override
  Future<ReportBundle> load(String id) async {
    final t = sampleInvoiceTemplate().copyWith(printerName: printerName);
    return ReportBundle(template: t, input: ReportInput(common: t.sampleData));
  }
}

Future<ReportFonts> _fonts() async {
  Uint8List read(String n) =>
      File('../../foundation/markdown_pdf/assets/fonts/$n').readAsBytesSync();
  return ReportFonts(
    regular: read('BIZUDPMincho-Regular.ttf'),
    bold: read('BIZUDPMincho-Bold.ttf'),
  );
}

const _office = PrinterInfo(name: 'Office LJ', isDefault: true);
const _zebra = PrinterInfo(name: 'Label-Zebra');

ReportPrintViewModel _vm(
  _Saver saver,
  _Printer printer, {
  IReportSource? source,
  String language = 'ja',
  String appPrinter = '',
}) => ReportPrintViewModel(
  source: source ?? const BundledReportSource(),
  saver: saver,
  printer: printer,
  loadFonts: _fonts,
  appPrinter: () => appPrinter,
  language: language,
);

int _pages(Uint8List pdf) =>
    RegExp(r'/Type */Page[^s]').allMatches(String.fromCharCodes(pdf)).length;

void main() {
  group('ViewModel', () {
    test('一覧を読んで先頭の帳票を開く。選ぶとページが戻る。言語・ページの切り替え', () async {
      final vm = _vm(_Saver(), _Printer([_office]));
      addTearDown(vm.dispose);
      await vm.reload();
      expect(
        vm.reports.map((r) => r.id),
        ['sample_invoice', 'sample_invoice_large', 'sample_barcode'],
      );
      expect(vm.selectedId, 'sample_invoice');
      expect(vm.resolver!.label('invoice.title'), '請求書');
      vm.setLanguage('en');
      expect(vm.resolver!.label('invoice.title'), 'Invoice');
      await vm.select('sample_barcode');
      expect(vm.selectedId, 'sample_barcode');
      expect(vm.page, 1);
      vm.setPage(9);
      expect(vm.page, 1, reason: 'ページは範囲に収まる');
    });

    test('大容量: 明細 5,000 行のストリームを読み、ページ割りとページ番号(開始番号だけを指定)', () async {
      final vm = _vm(_Saver(), _Printer([_office]));
      addTearDown(vm.dispose);
      await vm.select(BundledReportSource.largeId);
      // 1 ページ目 22 行 + 2 ページ目から 24 行
      expect(vm.pageCount, 1 + ((BundledReportSource.largeRows - 22) / 24).ceil());
      final footer = vm.template!.elementById('e9')!;
      expect(vm.resolver!.textOf(footer, page: 1), '1 / ${vm.pageCount}');
      vm.setStartPage(10);
      final last = vm.pageCount;
      expect(vm.resolver!.textOf(footer, page: 1), '10 / ${9 + last}');
      expect(vm.resolver!.textOf(footer, page: 2), '11 / ${9 + last}');
      vm.setStartPage(0);
      expect(vm.startPage, 1, reason: '1 未満は 1');
    });

    test('PDF を書き出す(帳票の名前・言語・開始番号を反映)。取り消しは何も通知しない', () async {
      final saver = _Saver();
      final vm = _vm(saver, _Printer([_office]));
      addTearDown(vm.dispose);
      await vm.reload();
      vm.setStartPage(3);
      await vm.exportPdf();
      expect(vm.notice, ReportNotice.exported);
      expect(String.fromCharCodes(saver.saved['sample_invoice.pdf']!.take(5)), '%PDF-');
      vm.clearNotice();
      saver.next = null;
      await vm.exportPdf();
      expect(vm.notice, isNull);
    });

    test('印刷プレビュー(PDF を作って表示)と、印刷ダイアログでの印刷', () async {
      final printer = _Printer([_office]);
      final vm = _vm(_Saver(), printer);
      addTearDown(vm.dispose);
      await vm.reload();
      expect(vm.previewPdf, isNull);
      await vm.openPdfPreview();
      expect(_pages(vm.previewPdf!), 1);
      // 言語を変えると、プレビューは作り直し(閉じる)
      vm.setLanguage('en');
      expect(vm.previewPdf, isNull);
      await vm.printWithDialog();
      expect(printer.dialogs, ['sample_invoice']);
      expect(vm.notice, ReportNotice.printed);
      vm.clearNotice();
      printer.dialogResult = false; // 取り消し
      await vm.printWithDialog();
      expect(vm.notice, isNull);
    });

    test('台帳の「印刷」ボタンから開いたとき(printAfterLoad)は、読み込みのあと、すぐ印刷ダイアログを出す', () async {
      final printer = _Printer([_office]);
      final vm = ReportPrintViewModel(
        source: const BundledReportSource(),
        saver: _Saver(),
        printer: printer,
        loadFonts: _fonts,
        printAfterLoad: true,
      );
      addTearDown(vm.dispose);
      await vm.reload();
      expect(printer.dialogs, ['sample_invoice']);
      expect(vm.printAfterLoad, isFalse, reason: '1 回だけ');
      await vm.reload();
      expect(printer.dialogs, hasLength(1));
    });

    test('台帳の「印刷」ボタン: 帳票の即時印刷が true なら、ダイアログなしでダイレクト印刷する(アプリの指定が優先)', () async {
      final printer = _Printer([_office, _zebra]);
      final vm = ReportPrintViewModel(
        source: const _DirectSource(true),
        saver: _Saver(),
        printer: printer,
        loadFonts: _fonts,
        printAfterLoad: true,
        appPrinter: () => 'Label-Zebra',
      );
      addTearDown(vm.dispose);
      await vm.reload();
      expect(printer.dialogs, isEmpty);
      expect(printer.direct.map((e) => e.$2), ['Label-Zebra']);
      expect(vm.notice, ReportNotice.directPrinted);
    });

    test('即時印刷が true で、プリンタの指定が無ければ、既定のプリンタへ送る', () async {
      final printer = _Printer([_zebra, _office]);
      final vm = ReportPrintViewModel(
        source: const _DirectSource(true),
        saver: _Saver(),
        printer: printer,
        loadFonts: _fonts,
      );
      addTearDown(vm.dispose);
      await vm.reload();
      await vm.printQuick();
      expect(printer.direct.map((e) => e.$2), ['Office LJ']);
      expect(printer.dialogs, isEmpty);
    });

    test('即時印刷が false なら、印刷ダイアログを出す', () async {
      final printer = _Printer([_office]);
      final vm = ReportPrintViewModel(
        source: const _DirectSource(false),
        saver: _Saver(),
        printer: printer,
        loadFonts: _fonts,
      );
      addTearDown(vm.dispose);
      await vm.reload();
      await vm.printQuick();
      expect(printer.direct, isEmpty);
      expect(printer.dialogs, hasLength(1));
    });

    test('拡大は、用紙の幅を表示の幅に合わせた大きさに対する割合(既定 100%。範囲に収まる)', () async {
      final vm = _vm(_Saver(), _Printer([_office]));
      addTearDown(vm.dispose);
      expect(vm.zoom, 1);
      vm.setZoom(10);
      expect(vm.zoom, ReportPrintViewModel.zoomMax);
      vm.setZoom(0);
      expect(vm.zoom, ReportPrintViewModel.zoomMin);
    });

    test('失敗は通知にする(取得元・フォント・保存)', () async {
      final broken = _vm(_Saver(), _Printer([]), source: _BrokenSource());
      addTearDown(broken.dispose);
      await broken.reload();
      expect(broken.notice, ReportNotice.loadFailed);
      final noFont = ReportPrintViewModel(
        source: const BundledReportSource(),
        saver: _Saver(),
        printer: _Printer([]),
        loadFonts: () async => throw StateError('no font'),
      );
      addTearDown(noFont.dispose);
      await noFont.reload();
      await noFont.exportPdf();
      expect(noFont.notice, ReportNotice.exportFailed);
      final missing = _vm(_Saver(), _Printer([]));
      addTearDown(missing.dispose);
      await missing.select('nothing');
      expect(missing.notice, ReportNotice.loadFailed);
    });
  });

  group('ダイレクト印刷(プレビューを出さずに、決まったプリンタへ)', () {
    Future<ReportPrintViewModel> open(
      _Printer printer, {
      String appPrinter = '',
      String reportPrinter = '',
    }) async {
      final vm = _vm(
        _Saver(),
        printer,
        appPrinter: appPrinter,
        source: _PrinterSource(reportPrinter),
      );
      addTearDown(vm.dispose);
      await vm.reload();
      return vm;
    }

    test('指定が無ければ、既定のプリンタへ', () async {
      final printer = _Printer([_zebra, _office]);
      final vm = await open(printer);
      await vm.directPrint();
      expect(printer.direct, [('r', 'Office LJ')]);
      expect(vm.notice, ReportNotice.directPrinted);
      expect(vm.noticeDetail, 'Office LJ');
      expect(vm.lastPrinterSource, PrinterSource.defaultPrinter);
      expect(printer.dialogs, isEmpty, reason: 'ダイアログは出さない');
      expect(vm.previewPdf, isNull, reason: 'プレビューは出さない');
    });

    test('帳票の共通部の指定が、既定のプリンタより優先', () async {
      final printer = _Printer([_zebra, _office]);
      final vm = await open(printer, reportPrinter: 'Label-Zebra');
      await vm.directPrint();
      expect(printer.direct, [('r', 'Label-Zebra')]);
      expect(vm.lastPrinterSource, PrinterSource.report);
    });

    test('アプリの指定が、帳票の共通部の指定より優先', () async {
      final printer = _Printer([_zebra, _office]);
      final vm = await open(printer, appPrinter: 'Office LJ', reportPrinter: 'Label-Zebra');
      await vm.directPrint();
      expect(printer.direct, [('r', 'Office LJ')]);
      expect(vm.lastPrinterSource, PrinterSource.app);
    });

    test('指定のプリンタが無いときは、別のプリンタへ回さず、通知する(印刷しない)', () async {
      final printer = _Printer([_zebra, _office]);
      final vm = await open(printer, appPrinter: 'Nothing');
      await vm.directPrint();
      expect(printer.direct, isEmpty);
      expect(vm.notice, ReportNotice.printerNotFound);
      expect(vm.noticeDetail, 'Nothing');
    });

    test('指定も既定のプリンタも無いときは、通知して印刷しない(プレビューには切り替えない)', () async {
      final printer = _Printer([_zebra]);
      final vm = await open(printer);
      await vm.directPrint();
      expect(printer.direct, isEmpty);
      expect(vm.notice, ReportNotice.noPrinter);
      expect(vm.previewPdf, isNull);
    });

    test('送れなかったときは通知にする(落ちない)', () async {
      final printer = _Printer([_office])..directResult = false;
      final vm = await open(printer);
      await vm.directPrint();
      expect(vm.notice, ReportNotice.directPrintFailed);
    });
  });

  group('アプリの指定の保存と復元', () {
    test('保存して、別のコンテナで復元できる(settings_keeper)', () async {
      final storage = InMemorySettingsStorage();
      ProviderContainer make() {
        final c = ProviderContainer(
          overrides: [settingsStorageProvider.overrideWithValue(storage)],
        );
        addTearDown(c.dispose);
        return c;
      }

      final a = make();
      a.read(reportSettingsAutoSaveProvider);
      a.read(reportAppPrinterProvider.notifier).set('  Label-Zebra ');
      expect(a.read(reportAppPrinterProvider), 'Label-Zebra');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final b = make();
      await b
          .read(settingsKeeperProvider)
          .restore(b.read(reportSettingsOriginatorProvider));
      expect(b.read(reportAppPrinterProvider), 'Label-Zebra');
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
      expect((e.groupId, e.groupLabel, e.label), ('report', '帳票', 'プレビューと印刷'));
      container.read(localeProvider.notifier).set(const Locale('en'));
      e = module.menuEntries(ref).single;
      expect((e.groupLabel, e.label), ('Reports', 'Preview and print'));
    });

    testWidgets('画面: プレビュー・帳票の言語・開始ページ・印刷プレビュー・ダイレクト印刷・PDF の書き出し・使用言語', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1700, 1100);
      addTearDown(tester.view.reset);
      final saver = _Saver();
      final printer = _Printer([_zebra, _office]);
      final container = ProviderContainer(
        overrides: [
          reportPdfSaverProvider.overrideWithValue(saver),
          reportFontsProvider.overrideWithValue(_fonts),
          reportPrinterProvider.overrideWithValue(printer),
          // 印刷プレビューは、プラグインを使わない代役の画面
          reportPreviewBuilderProvider.overrideWithValue(
            (context, pdf, name) => Center(child: Text('PREVIEW $name ${pdf.length > 100}')),
          ),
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
      expect(find.text('プレビューと印刷'), findsOneWidget);
      expect(find.text('請求書(見本)'), findsOneWidget);
      expect(find.text('株式会社サンプル'), findsOneWidget);
      expect(find.text('既定のプリンタ: Office LJ'), findsOneWidget);
      // 開始ページ番号
      await tester.enterText(find.byKey(const ValueKey('start-page')), '7');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('7 / 7'), findsOneWidget, reason: 'フッターの {page} / {pages}');
      // バーコードの票へ。帳票の言語は、画面の言語とは別
      await tester.tap(find.byKey(const ValueKey('report-sample_barcode')));
      await tester.pumpAndSettle();
      expect(find.text('WP0001234'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('report-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('en').last);
      await tester.pumpAndSettle();
      expect(find.text('Work order barcodes'), findsOneWidget);
      expect(find.text('プレビューと印刷'), findsOneWidget, reason: '画面の言語は日本語のまま');
      // アプリの指定(プリンタ)→ ダイレクト印刷はそのプリンタへ。ダイアログ・プレビューは出ない
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Label-Zebra').last);
      await tester.pumpAndSettle();
      expect(container.read(reportAppPrinterProvider), 'Label-Zebra');
      await tester.runAsync(() async {
        await tester.tap(find.text('ダイレクト印刷'));
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pump();
      expect(printer.direct, [('sample_barcode', 'Label-Zebra')]);
      expect(find.textContaining('ダイレクト印刷を送りました'), findsOneWidget);
      expect(find.textContaining('アプリの指定'), findsWidgets);
      expect(find.textContaining('PREVIEW'), findsNothing);
      // 印刷プレビュー(PDF のページ表示)を開く・閉じる
      await tester.runAsync(() async {
        await tester.tap(find.text('印刷プレビュー'));
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pump();
      expect(find.textContaining('PREVIEW sample_barcode true'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('close-preview')));
      await tester.pump();
      expect(find.textContaining('PREVIEW'), findsNothing);
      // PDF の書き出し
      await tester.runAsync(() async {
        await tester.tap(find.text('PDF を書き出す'));
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pump();
      expect(saver.saved.keys, ['sample_barcode.pdf']);
      // 使用言語を変えると、画面の文字が変わる
      container.read(localeProvider.notifier).set(const Locale('en'));
      await tester.pumpAndSettle();
      expect(find.text('Preview and print'), findsOneWidget);
      expect(find.text('Direct print'), findsOneWidget);
    });
  });
}
