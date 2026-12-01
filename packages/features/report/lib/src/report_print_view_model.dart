import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'report_services.dart';
import 'report_source.dart';

/// 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。
enum ReportNotice { exported, exportFailed, loadFailed }

/// 帳票の出力の ViewModel(MVVM の VM)。帳票を選び、データを差し込んだプレビューと PDF の書き出しを持つ。
///
/// 取得元([IReportSource])・保存先([IReportPdfSaver])・フォントは外から受け取る(画面の部品を知らない)。
/// 失敗は例外にせず [notice] に入れる。
class ReportPrintViewModel extends ViewModel {
  ReportPrintViewModel({
    required this.source,
    required this.saver,
    required this.loadFonts,
    this.language = 'ja',
    this.renderer = const ReportPdfRenderer(),
  });

  final IReportSource source;
  final IReportPdfSaver saver;
  final Future<ReportFonts> Function() loadFonts;
  final ReportPdfRenderer renderer;

  /// 帳票の言語(固定ラベルの言語。画面の言語とは別)。
  String language;

  List<ReportSummary> reports = const [];
  String? selectedId;
  ReportBundle? bundle;
  int page = 1;
  double zoom = 2;
  ReportNotice? notice;
  String noticeDetail = '';

  late final actReload = ViewAction(reload);
  late final actExport = ViewAction(
    exportPdf,
    canRun: () => bundle != null && !isBusy,
  );

  /// 帳票の言語の選択肢(ja・en・選んだ帳票のラベルにある言語)。
  List<String> get languages => [
    ...{'ja', 'en', ...?bundle?.template.labelCatalog.languages},
  ];

  ReportResolver? get resolver {
    final b = bundle;
    if (b == null) return null;
    return ReportResolver(
      template: b.template,
      data: b.data,
      language: language,
      now: _now,
    );
  }

  /// 日付の変数(`{today}`)の基準。テストで固定できる。
  DateTime? _now;
  set now(DateTime? value) => _now = value;

  int get pageCount => resolver?.pageCount ?? 1;

  /// 一覧を読み、先頭の帳票を開く。
  Future<void> reload() async {
    final list = await runBusy(source.list);
    if (list == null) return _fail(ReportNotice.loadFailed);
    reports = list;
    final keep = selectedId;
    final id = list.any((r) => r.id == keep) ? keep : list.firstOrNull?.id;
    if (id == null) {
      selectedId = null;
      bundle = null;
      notifyListeners();
      return;
    }
    await select(id);
  }

  Future<void> select(String id) async {
    final loaded = await runBusy(() => source.load(id));
    if (loaded == null) return _fail(ReportNotice.loadFailed);
    selectedId = id;
    bundle = loaded;
    page = 1;
    notice = null;
    actExport.refresh();
    notifyListeners();
  }

  void setLanguage(String code) {
    language = code;
    notifyListeners();
  }

  void setPage(int value) {
    page = value.clamp(1, pageCount);
    notifyListeners();
  }

  void setZoom(double value) {
    zoom = value.clamp(1, 5).toDouble();
    notifyListeners();
  }

  void clearNotice() {
    if (notice == null) return;
    notice = null;
    noticeDetail = '';
    notifyListeners();
  }

  /// PDF を作って、保存先を選んで書く。
  Future<void> exportPdf() async {
    final b = bundle;
    if (b == null) return;
    try {
      final bytes = await renderer.render(
        b.template,
        fonts: await loadFonts(),
        data: b.data,
        language: language,
        now: _now,
      );
      final name = selectedId ?? 'report';
      final path = await saver.save(fileName: '$name.pdf', bytes: bytes);
      if (path == null) return;
      notice = ReportNotice.exported;
      noticeDetail = path;
    } on Object catch (e) {
      notice = ReportNotice.exportFailed;
      noticeDetail = '$e';
    }
    notifyListeners();
  }

  void _fail(ReportNotice n) {
    notice = n;
    noticeDetail = '${error ?? ''}';
    notifyListeners();
  }

  @override
  void dispose() {
    actReload.dispose();
    actExport.dispose();
    super.dispose();
  }
}
