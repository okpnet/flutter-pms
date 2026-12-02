import 'dart:convert';
import 'dart:typed_data';

import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'master/report_master.dart';
import 'report_services.dart';
import 'report_source.dart';

/// 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。
enum ReportNotice {
  exported,
  exportFailed,
  loadFailed,

  /// 明細に、読めない行があった(読み飛ばした。件数は detail)。
  badRows,

  /// 印刷ダイアログで印刷した。
  printed,
  printFailed,

  /// ダイレクト印刷を送った(プリンタ名は detail)。
  directPrinted,
  directPrintFailed,

  /// ダイレクト印刷: 指定の名前のプリンタが無い(名前は detail)。
  printerNotFound,

  /// ダイレクト印刷: 指定が無く、既定のプリンタも無い。
  noPrinter,

  /// 画面の標準のレポートを切り替えた。
  standardChanged,
  standardFailed,

  /// 「利用できるキー」のファイルを書き出した(保存先は detail)。
  keysExported,
  keysExportFailed,
}

/// 帳票の出力の ViewModel(MVVM の VM)。帳票を選び、データを差し込んだプレビュー・PDF の書き出し・
/// 印刷プレビュー・印刷・**ダイレクト印刷**を持つ。画面の部品を知らない。
///
/// 取得元・保存先・印刷の窓口・フォントは外から受け取る。**ページ番号は開始番号([startPage])だけを受け付け**、
/// 振るのはライブラリ(`ReportResolver`)。ダイレクト印刷のプリンタは、アプリの指定([appPrinter])>
/// 帳票の共通部([ReportTemplate.printerName])> 既定のプリンタ の順([PrinterResolver])。決まらないときは、
/// 通知にして印刷しない(プレビューには切り替えない)。失敗は例外にせず [notice] に入れる。
class ReportPrintViewModel extends ViewModel {
  ReportPrintViewModel({
    required this.source,
    required this.saver,
    required this.printer,
    required this.loadFonts,
    String Function()? appPrinter,
    this.accessPath,
    this.memoryKey,
    this.initialReportId,
    this.rememberedId,
    this.onChosen,
    this.gateway,
    this.canManage = false,
    this.printAfterLoad = false,
    this.language = 'ja',
    this.renderer = const ReportPdfRenderer(),
    this.printerResolver = const PrinterResolver(),
  }) : _appPrinter = appPrinter ?? (() => '');

  final IReportSource source;

  /// 読み込みが終わったら、すぐ印刷ダイアログを出す(台帳の「印刷」ボタンから開いたとき)。
  bool printAfterLoad;
  final IReportPdfSaver saver;
  final IReportPrinter printer;
  final Future<ReportFonts> Function() loadFonts;
  final ReportPdfRenderer renderer;
  final PrinterResolver printerResolver;
  final String Function() _appPrinter;

  /// レポートを引く画面(アクセスパス)。null は、組み込みの見本の一覧。
  final String? accessPath;

  /// 利用者の選択の記憶のキー(画面と種類ごと)。無いときは [accessPath]。
  final String? memoryKey;
  String? get _scopeKey => memoryKey ?? accessPath;

  /// 画面から指定されたレポート(一覧の id)。最初に開くレポートの第 1 候補。
  final String? initialReportId;

  /// 利用者が、この画面で最後に選んだレポート(第 2 候補。その次は、その画面の標準)。
  final String? rememberedId;

  /// 利用者がレポートを選んだとき(画面ごとの選択を、端末の設定に残す)。
  final void Function(String accessPath, String reportId)? onChosen;

  /// レポートマスタの窓口(標準の切り替え)。
  final IReportMasterGateway? gateway;

  /// レポートの管理(標準にする)ができるか。
  final bool canManage;

  /// アプリが指定したダイレクト印刷のプリンタ(空は指定なし)。
  String get appPrinter => _appPrinter();

  /// 帳票の言語(固定ラベルの言語。画面の言語とは別)。
  String language;

  /// 開始のページ番号(ページ番号の指定はこれだけ)。
  int startPage = 1;

  List<ReportSummary> reports = const [];
  String? selectedId;
  ReportTemplate? template;
  ReportResolver? _base;
  DataKeyCatalog? _catalog;

  /// 帳票に差し込めるキーがあるか(提供元が教えるとき)。
  bool get hasKeys => _catalog != null;
  ReportResolver? _resolved;
  Uint8List? _pdf;
  int page = 1;
  /// 拡大の割合。1 = 表示の幅に用紙の幅を合わせた大きさ(画面の大きさに追随する)。
  double zoom = 1;
  ReportNotice? notice;
  String noticeDetail = '';

  /// 使えるプリンタ(画面の選択肢)。[refreshPrinters] で読む。
  List<PrinterInfo> printers = const [];

  /// 印刷プレビュー(PDF のページ表示)を出しているときの PDF。null は、用紙の表示。
  Uint8List? previewPdf;

  /// 最後のダイレクト印刷で、プリンタを何で決めたか。
  PrinterSource? lastPrinterSource;

  ReportResolver? get resolver {
    final base = _base;
    if (base == null) return null;
    return _resolved ??= base.copyWith(language: language, startPage: startPage);
  }

  late final actReload = ViewAction(reload);
  late final actExport = ViewAction(exportPdf, canRun: _ready);

  /// 帳票に差し込めるキー(画面が渡す変数名)のファイルを書き出す。帳票作成アプリが取り込み、キーを選んで割り当てる。
  late final actExportKeys = ViewAction(exportKeys, canRun: () => _catalog != null);
  late final actPreview = ViewAction(openPdfPreview, canRun: _ready);
  late final actPrint = ViewAction(printWithDialog, canRun: _ready);
  late final actDirectPrint = ViewAction(directPrint, canRun: _ready);
  late final actSetStandard = ViewAction(setStandard, canRun: _canSetStandard);

  ReportSummary? get selectedSummary =>
      reports.where((r) => r.id == selectedId).firstOrNull;

  /// 選んでいるレポートを、その画面の標準にできるか(管理者・DB のレポート・まだ標準でない)。
  bool _canSetStandard() {
    final r = selectedSummary;
    return canManage &&
        gateway != null &&
        accessPath != null &&
        r != null &&
        !r.isBundled &&
        !r.isStandard &&
        !isBusy;
  }

  bool _ready() => template != null && !isBusy;

  /// 帳票の言語の選択肢(ja・en・選んだ帳票のラベルにある言語)。
  List<String> get languages => [
    ...{'ja', 'en', ...?template?.labelCatalog.languages},
  ];

  int get pageCount => resolver?.pageCount ?? 1;

  /// 一覧を読み、先頭の帳票を開く。
  Future<void> reload() async {
    final list = await runBusy(source.list);
    if (list == null) return _fail(ReportNotice.loadFailed);
    reports = list;
    // 最初に開くレポート: いまの選択 > 画面の指定 > 利用者が最後に選んだもの > その画面の標準 > 先頭
    // (一覧に無いものは、次の候補にする)
    final standard = (list.where((r) => r.isStandard).firstOrNull ?? list.firstOrNull)?.id;
    final candidates = [selectedId, initialReportId, rememberedId, standard];
    final id = candidates.firstWhere(
      (c) => c != null && list.any((r) => r.id == c),
      orElse: () => null,
    );
    if (id == null) {
      selectedId = null;
      template = null;
      _base = null;
      _invalidate();
      notifyListeners();
      return;
    }
    await select(id);
    // 選んだレポートが読めない(壊れた定義)ときも、画面は開く。その画面の標準に切り替え、失敗は通知に残す
    if (selectedId != id && standard != null && standard != id) {
      final detail = noticeDetail;
      await select(standard);
      _set(ReportNotice.loadFailed, detail);
    }
    if (printAfterLoad) {
      printAfterLoad = false;
      if (template != null) await printQuick();
    }
  }

  /// 利用者が一覧から選ぶ(選んだものを、画面ごとに覚える)。
  Future<void> choose(String id) async {
    final path = _scopeKey;
    if (path != null) onChosen?.call(path, id);
    await select(id);
  }

  Future<void> select(String id) async {
    final loaded = await runBusy(() async {
      final bundle = await source.load(id);
      final resolver = await ReportResolver.fromInput(
        bundle.template,
        bundle.input,
        language: language,
        startPage: startPage,
      );
      return (bundle, resolver);
    });
    if (loaded == null) return _fail(ReportNotice.loadFailed);
    selectedId = id;
    template = loaded.$1.template;
    _base = loaded.$2;
    _catalog = loaded.$1.catalog;
    page = 1;
    previewPdf = null;
    _invalidate();
    notice = null;
    noticeDetail = '';
    if (loaded.$2.badLines.isNotEmpty) {
      notice = ReportNotice.badRows;
      noticeDetail = '${loaded.$2.badLines.length}';
    }
    _refreshActions();
    notifyListeners();
  }

  void _invalidate() {
    _resolved = null;
    _pdf = null;
  }

  void _refreshActions() {
    for (final a in [actExport, actExportKeys, actPreview, actPrint, actDirectPrint, actSetStandard]) {
      a.refresh();
    }
  }

  void setLanguage(String code) {
    language = code;
    _invalidate();
    previewPdf = null;
    notifyListeners();
  }

  /// 開始のページ番号を変える(1 以上)。
  void setStartPage(int value) {
    startPage = value < 1 ? 1 : value;
    _invalidate();
    previewPdf = null;
    notifyListeners();
  }

  void setPage(int value) {
    page = value.clamp(1, pageCount);
    notifyListeners();
  }

  static const double zoomMin = 0.5;
  static const double zoomMax = 3;

  void setZoom(double value) {
    zoom = value.clamp(zoomMin, zoomMax).toDouble();
    notifyListeners();
  }

  void clearNotice() {
    if (notice == null) return;
    notice = null;
    noticeDetail = '';
    notifyListeners();
  }

  /// 選んでいるレポートを、その画面の標準にする(管理者だけ。DB 関数 `report_set_default`)。
  Future<void> setStandard() async {
    final g = gateway;
    final r = selectedSummary;
    if (g == null || r == null || !_canSetStandard()) return;
    try {
      await g.setDefault(r.id.startsWith(MasterReportSource.dbPrefix) ? r.id.substring(MasterReportSource.dbPrefix.length) : r.id);
      await reload();
      _set(ReportNotice.standardChanged, '');
    } on Object catch (e) {
      _set(ReportNotice.standardFailed, '$e');
    }
  }

  /// 使えるプリンタの一覧を読み直す。
  Future<void> refreshPrinters() async {
    printers = await printer.listPrinters();
    notifyListeners();
  }

  /// 印刷プレビューを閉じる(用紙の表示に戻る)。
  void closePdfPreview() {
    previewPdf = null;
    notifyListeners();
  }

  Future<Uint8List> _buildPdf() async {
    final cached = _pdf;
    if (cached != null) return cached;
    final r = resolver!;
    final result = await renderer.renderResolved(r, fonts: await loadFonts());
    return _pdf = result.bytes;
  }

  String get _name => selectedId ?? 'report';

  /// PDF を作って、保存先を選んで書く。
  Future<void> exportPdf() async {
    if (template == null) return;
    try {
      final path = await saver.save(
        fileName: '$_name.pdf',
        bytes: await _buildPdf(),
      );
      if (path == null) return;
      _set(ReportNotice.exported, path);
    } on Object catch (e) {
      _set(ReportNotice.exportFailed, '$e');
    }
  }

  /// 「利用できるキー」のファイル(JSON)を、保存先を選んで書く。
  Future<void> exportKeys() async {
    final catalog = _catalog;
    if (catalog == null) return;
    try {
      final text = const JsonEncoder.withIndent('  ').convert(catalog.toJson());
      final path = await saver.save(
        fileName: 'keys_${_name.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_')}.json',
        bytes: Uint8List.fromList(utf8.encode(text)),
      );
      if (path == null) return;
      _set(ReportNotice.keysExported, path);
    } on Object catch (e) {
      _set(ReportNotice.keysExportFailed, '$e');
    }
  }

  /// 印刷プレビュー(PDF のページ表示)を開く。
  Future<void> openPdfPreview() async {
    if (template == null) return;
    try {
      previewPdf = await _buildPdf();
      notice = null;
      notifyListeners();
    } on Object catch (e) {
      _set(ReportNotice.printFailed, '$e');
    }
  }

  /// システムの印刷ダイアログを出して、印刷する(取り消しは通知なし)。
  Future<void> printWithDialog() async {
    if (template == null) return;
    try {
      final ok = await printer.printWithDialog(await _buildPdf(), name: _name);
      if (ok) _set(ReportNotice.printed, '');
    } on Object catch (e) {
      _set(ReportNotice.printFailed, '$e');
    }
  }

  /// 台帳の「印刷」ボタン: プリンタが指定されているとき(アプリの指定・帳票の共通部の指定)は、ダイアログを出さずに
  /// ダイレクト印刷する。指定が無い(既定のプリンタだけ)・プリンタを調べられないときは、印刷ダイアログを出す
  /// (意図しないプリンタへ、すぐ出さないため)。
  Future<void> printQuick() async {
    final t = template;
    if (t == null) return;
    var direct = false;
    try {
      final list = await printer.listPrinters();
      final r = printerResolver.resolve(
        appPrinter: appPrinter,
        reportPrinter: t.printerName,
        printers: list,
      );
      // 指定したプリンタが無いとき(specifiedNotFound)も、ダイレクト印刷の結果として知らせる
      direct =
          (r.isChosen && r.source != PrinterSource.defaultPrinter) ||
          r.problem == PrinterProblem.specifiedNotFound;
    } on Object {
      direct = false;
    }
    if (direct) {
      await directPrint();
    } else {
      await printWithDialog();
    }
  }

  /// **ダイレクト印刷**: プレビュー・ダイアログを出さずに、決まったプリンタへ送る。
  Future<void> directPrint() async {
    final t = template;
    if (t == null) return;
    try {
      final list = await printer.listPrinters();
      printers = list;
      final r = printerResolver.resolve(
        appPrinter: appPrinter,
        reportPrinter: t.printerName,
        printers: list,
      );
      if (!r.isChosen) {
        return _set(
          r.problem == PrinterProblem.specifiedNotFound
              ? ReportNotice.printerNotFound
              : ReportNotice.noPrinter,
          r.specifiedName,
        );
      }
      final sent = await printer.directPrint(
        await _buildPdf(),
        r.printer!,
        name: _name,
      );
      lastPrinterSource = r.source;
      _set(
        sent ? ReportNotice.directPrinted : ReportNotice.directPrintFailed,
        r.printer!.name,
      );
    } on Object catch (e) {
      _set(ReportNotice.directPrintFailed, '$e');
    }
  }

  void _set(ReportNotice n, String detail) {
    notice = n;
    noticeDetail = detail;
    notifyListeners();
  }

  void _fail(ReportNotice n) => _set(n, '${error ?? ''}');

  @override
  void dispose() {
    actReload.dispose();
    actExport.dispose();
    actExportKeys.dispose();
    actPreview.dispose();
    actPrint.dispose();
    actDirectPrint.dispose();
    actSetStandard.dispose();
    super.dispose();
  }
}
