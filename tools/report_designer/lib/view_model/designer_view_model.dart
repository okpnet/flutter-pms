import 'dart:convert';

import 'package:localized_values/localized_values.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:undo_redo/lib.dart';

import '../io/report_files.dart';

/// 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。
enum DesignerNotice {
  saved,
  opened,
  exported,
  openFailed,
  saveFailed,
  exportFailed,
  invalidFile,
  labelsImported,
}

/// 帳票作成の ViewModel(MVVM の VM)。帳票の定義・選択・表示の状態と、すべての操作を持ち、画面の部品を知らない。
///
/// 変更は不変の [ReportTemplate] を作り直して行い、Undo/Redo(`undo_redo`)に積む。ドラッグ中は途中の値を
/// 積まず([beginGesture] ~ [endGesture])、終わったときに 1 件として積む。ファイルの出し入れは [ReportFiles]、
/// フォントは [loadFonts] を外から受け取る(テストで差し替える)。
class DesignerViewModel extends ViewModel {
  DesignerViewModel({
    required this.files,
    required this.loadFonts,
    ReportTemplate? initial,
    this.renderer = const ReportPdfRenderer(),
  }) : _template = initial ?? const ReportTemplate() {
    _dataText = _pretty(_template.sampleData);
    _revalidate();
  }

  final ReportFiles files;
  final Future<ReportFonts> Function() loadFonts;
  final ReportPdfRenderer renderer;

  ReportTemplate _template;
  UndoStack _undo = UndoStack(limit: 200);
  final List<String> _extraLanguages = [];
  String _dataText = '';
  bool _dataInvalid = false;
  List<ReportProblem> _problems = const [];

  String? _selectedId;
  String previewLanguage = 'ja';
  String uiLanguage = 'ja';
  bool showData = true;

  /// 画面の拡大(1 mm あたりの画素数)。
  double zoom = 3;

  /// 位置・大きさを丸める単位(mm。0 は丸めない)。
  double snapMm = 1;
  int previewPage = 1;
  String? filePath;
  bool dirty = false;
  DesignerNotice? notice;
  String noticeDetail = '';

  ReportTemplate? _gestureStart;
  ReportElement? _gestureElement;

  ReportTemplate get template => _template;
  String? get selectedId => _selectedId;
  ReportElement? get selected =>
      _selectedId == null ? null : _template.elementById(_selectedId!);
  List<ReportProblem> get problems => _problems;
  String get dataText => _dataText;
  bool get dataInvalid => _dataInvalid;
  bool get canUndo => _undo.isUndo;
  bool get canRedo => _undo.isRedo;

  /// 言語の一覧(日本語・英語・帳票のラベルにある言語・足した言語)。
  List<String> get languages => [
    ...{
      'ja',
      'en',
      ..._template.labelCatalog.languages,
      ..._extraLanguages,
    },
  ];

  ReportResolver get resolver => ReportResolver(
    template: _template,
    data: showData ? _template.sampleData : const {},
    language: previewLanguage,
    now: DateTime(2026, 12, 1),
  );

  int get pageCount => ReportResolver(
    template: _template,
    data: _template.sampleData,
  ).pageCount;

  // ---- ViewModel の操作(ボタンに結び付ける) ----
  late final actNew = ViewAction.sync(newBlank);
  late final actNewSample = ViewAction.sync(newSample);
  late final actOpen = ViewAction(open);
  late final actSave = ViewAction(save);
  late final actSaveAs = ViewAction(saveAs);
  late final actExport = ViewAction(exportPdf);
  late final actImportLabels = ViewAction(importLabels);
  late final actUndo = ViewAction.sync(undo, canRun: () => canUndo);
  late final actRedo = ViewAction.sync(redo, canRun: () => canRedo);
  late final actDelete = ViewAction.sync(deleteSelected, canRun: () => selected != null);
  late final actDuplicate = ViewAction.sync(duplicateSelected, canRun: () => selected != null);
  late final actFront = ViewAction.sync(() => reorderSelected(toFront: true), canRun: () => selected != null);
  late final actBack = ViewAction.sync(() => reorderSelected(toFront: false), canRun: () => selected != null);

  List<ViewAction> get _actions => [
    actNew, actNewSample, actOpen, actSave, actSaveAs, actExport, actImportLabels,
    actUndo, actRedo, actDelete, actDuplicate, actFront, actBack,
  ];

  @override
  void dispose() {
    for (final a in _actions) {
      a.dispose();
    }
    super.dispose();
  }

  void _refreshActions() {
    for (final a in [actUndo, actRedo, actDelete, actDuplicate, actFront, actBack]) {
      a.refresh();
    }
  }

  // ---- 表示 ----
  void select(String? id) {
    if (_selectedId == id) return;
    _selectedId = id;
    _changed(markDirty: false);
  }

  void setPreviewLanguage(String code) {
    previewLanguage = code;
    _changed(markDirty: false);
  }

  void setUiLanguage(String code) {
    uiLanguage = code;
    notifyListeners();
  }

  void setShowData(bool value) {
    showData = value;
    notifyListeners();
  }

  void setZoom(double value) {
    zoom = value.clamp(1, 8).toDouble();
    notifyListeners();
  }

  void setPreviewPage(int page) {
    previewPage = page.clamp(1, pageCount);
    notifyListeners();
  }

  void clearNotice() {
    if (notice == null) return;
    notice = null;
    noticeDetail = '';
    notifyListeners();
  }

  // ---- 定義の変更(Undo/Redo に積む) ----
  void _commit(ReportTemplate next) {
    if (identical(next, _template)) return;
    _undo.push(
      ValueUndoCommand<ReportTemplate>(
        currentValue: _template,
        valueToApply: next,
        execute: (t) {
          _template = t!;
          _changed();
        },
      ),
    );
  }

  void _changed({bool markDirty = true}) {
    if (markDirty) dirty = true;
    if (_selectedId != null && _template.elementById(_selectedId!) == null) {
      _selectedId = null;
    }
    final pages = pageCount;
    if (previewPage > pages) previewPage = pages;
    _revalidate();
    _refreshActions();
    notifyListeners();
  }

  void _revalidate() {
    _problems = const ReportValidator().validate(
      _template,
      languages: _template.labelCatalog.languages.toList(),
    );
  }

  void undo() {
    if (_undo.undo()) _afterUndo();
  }

  void redo() {
    if (_undo.redo()) _afterUndo();
  }

  void _afterUndo() {
    _dataText = _pretty(_template.sampleData);
    _dataInvalid = false;
    _changed();
  }

  double _snap(double v) => snapMm <= 0 ? v : (v / snapMm).roundToDouble() * snapMm;

  /// 要素を足す(選択する)。
  void addElement(ElementKind kind) {
    final id = _template.nextElementId();
    final n = _template.elements.length % 8;
    final m = _template.page.marginMm;
    final base = ReportElement(
      id: id,
      kind: kind,
      x: m + 4.0 * n,
      y: m + 4.0 * n,
    );
    final e = switch (kind) {
      ElementKind.text => base.copyWith(text: 'text', w: 50),
      ElementKind.label => base.copyWith(w: 40),
      ElementKind.field => base.copyWith(w: 50),
      ElementKind.rect => base.copyWith(w: 40, h: 20, borderWidth: 0.3),
      ElementKind.line => base.copyWith(w: 60, h: 0.4, borderWidth: 0.3),
      ElementKind.table => base.copyWith(
        w: 120,
        h: 50,
        rowsBinding: 'items',
        columns: const [
          TableColumn(field: 'name', widthMm: 70),
          TableColumn(field: 'amount', widthMm: 50, align: TextAlignment.right),
        ],
      ),
    };
    _selectedId = id;
    _commit(_template.copyWith(elements: [..._template.elements, e]));
  }

  /// 要素を変える(選んでいる要素でなくてもよい)。
  void update(String id, ReportElement Function(ReportElement e) change) {
    final cur = _template.elementById(id);
    if (cur == null) return;
    final next = change(cur);
    _commit(
      _template.copyWith(
        elements: [for (final e in _template.elements) e.id == id ? next : e],
      ),
    );
  }

  /// ラベルの要素のキーを変える。一覧に無いキーは、空の値で一覧に足す(続けて翻訳を入れられる)。
  void setLabelKey(String id, String key) {
    final k = key.trim();
    var labels = _template.labelCatalog;
    if (k.isNotEmpty && !labels.contains(k)) labels = labels.withValue(k, 'ja', '');
    final cur = _template.elementById(id);
    if (cur == null) return;
    _commit(
      _template.copyWith(
        labels: labels,
        elements: [
          for (final e in _template.elements) e.id == id ? e.copyWith(labelKey: k) : e,
        ],
      ),
    );
  }

  void deleteSelected() {
    final id = _selectedId;
    if (id == null) return;
    _selectedId = null;
    _commit(
      _template.copyWith(
        elements: [for (final e in _template.elements) if (e.id != id) e],
      ),
    );
  }

  void duplicateSelected() {
    final e = selected;
    if (e == null) return;
    final id = _template.nextElementId();
    _selectedId = id;
    _commit(
      _template.copyWith(
        elements: [..._template.elements, e.copyWith(id: id, x: e.x + 5, y: e.y + 5)],
      ),
    );
  }

  void reorderSelected({required bool toFront}) {
    final e = selected;
    if (e == null) return;
    final rest = [for (final x in _template.elements) if (x.id != e.id) x];
    _commit(_template.copyWith(elements: toFront ? [...rest, e] : [e, ...rest]));
  }

  void setPage(PageSetup page) => _commit(_template.copyWith(page: page));

  void setName(String name) => _commit(_template.copyWith(name: name));

  // ---- ドラッグ(途中の値は積まず、終わったときに 1 件として積む) ----
  void beginGesture(String id) {
    _gestureStart = _template;
    _gestureElement = _template.elementById(id);
    _selectedId = id;
    notifyListeners();
  }

  /// 開始位置からの移動量(mm)で動かす。
  void dragMove(double dxMm, double dyMm) {
    final start = _gestureElement;
    if (start == null) return;
    _live(start.copyWith(x: _snap(start.x + dxMm), y: _snap(start.y + dyMm)));
  }

  /// 開始の大きさからの変化量(mm)で大きさを変える。
  void dragResize(double dwMm, double dhMm) {
    final start = _gestureElement;
    if (start == null) return;
    final w = _snap(start.w + dwMm);
    final h = _snap(start.h + dhMm);
    _live(start.copyWith(w: w < 1 ? 1 : w, h: h < 0.2 ? 0.2 : h));
  }

  void _live(ReportElement next) {
    _template = _template.copyWith(
      elements: [for (final e in _template.elements) e.id == next.id ? next : e],
    );
    _changed();
  }

  void endGesture() {
    final start = _gestureStart;
    _gestureStart = null;
    _gestureElement = null;
    if (start == null || identical(start, _template)) return;
    final end = _template;
    _undo.push(
      ValueUndoCommand<ReportTemplate>(
        currentValue: start,
        valueToApply: end,
        execute: (t) {
          _template = t!;
          _changed();
        },
      ),
      isImmediately: false,
    );
    _refreshActions();
  }

  // ---- 固定ラベル ----
  void setLabel(String key, String language, String text) =>
      _commit(_template.copyWith(labels: _template.labelCatalog.withValue(key, language, text)));

  /// キーを足す。空・既にあるときは何もしない。足したら true。
  bool addLabelKey(String key) {
    final k = key.trim();
    if (k.isEmpty || _template.labelCatalog.contains(k)) return false;
    _commit(_template.copyWith(labels: _template.labelCatalog.withValue(k, 'ja', '')));
    return true;
  }

  void removeLabelKey(String key) =>
      _commit(_template.copyWith(labels: _template.labelCatalog.without(key)));

  /// キーの名前を変える(使っている要素・表の列のキーも一緒に直す)。
  void renameLabelKey(String from, String to) {
    final t = to.trim();
    final labels = _template.labelCatalog.renamed(from, t);
    if (t.isEmpty || identical(labels, _template.labelCatalog)) return;
    _commit(
      _template.copyWith(
        labels: labels,
        elements: [
          for (final e in _template.elements)
            e.copyWith(
              labelKey: e.labelKey == from ? t : e.labelKey,
              columns: [
                for (final c in e.columns)
                  c.labelKey == from ? c.copyWith(labelKey: t) : c,
              ],
            ),
        ],
      ),
    );
  }

  void addLanguage(String code) {
    final c = code.trim().toLowerCase();
    if (c.isEmpty || languages.contains(c)) return;
    _extraLanguages.add(c);
    notifyListeners();
  }

  /// 外から注入したラベル(JSON の `Map`)を、帳票のラベルへ上書きして取り込む。
  void importLabelCatalog(LabelCatalog catalog) {
    _commit(_template.copyWith(labels: _template.labelCatalog.merge(catalog)));
    notice = DesignerNotice.labelsImported;
    noticeDetail = '';
    notifyListeners();
  }

  // ---- 確認用のデータ ----
  void setSampleDataText(String text) {
    _dataText = text;
    try {
      final v = jsonDecode(text.trim().isEmpty ? '{}' : text);
      if (v is! Map) throw const FormatException('object');
      _dataInvalid = false;
      _commit(_template.copyWith(sampleData: Map<String, Object?>.from(v)));
      notifyListeners();
    } on FormatException {
      _dataInvalid = true;
      notifyListeners();
    }
  }

  // ---- ファイル ----
  void _reset(ReportTemplate t, {String? path}) {
    _template = t;
    _undo = UndoStack(limit: 200);
    _selectedId = null;
    filePath = path;
    dirty = false;
    previewPage = 1;
    _dataText = _pretty(t.sampleData);
    _dataInvalid = false;
    _changed(markDirty: false);
  }

  void newBlank() => _reset(const ReportTemplate());

  void newSample() => _reset(sampleInvoiceTemplate());

  Future<void> open() async {
    final path = await files.pickOpen();
    if (path == null) return;
    try {
      final json = jsonDecode(await files.readText(path));
      if (json is! Map) throw const FormatException('object');
      _reset(ReportTemplate.fromJson(Map<String, Object?>.from(json)), path: path);
      _notify(DesignerNotice.opened);
    } on FormatException {
      _notify(DesignerNotice.invalidFile, path);
    } on Object catch (e) {
      _notify(DesignerNotice.openFailed, '$e');
    }
  }

  Future<void> save() async {
    if (filePath == null) return saveAs();
    await _write(filePath!);
  }

  Future<void> saveAs() async {
    final name = _template.name.isEmpty ? 'report' : _template.name;
    try {
      final path = await files.saveTextAs(suggestedName: '$name.json', text: _encode());
      if (path == null) return;
      _saved(path);
    } on Object catch (e) {
      _notify(DesignerNotice.saveFailed, '$e');
    }
  }

  Future<void> _write(String path) async {
    try {
      await files.writeText(path, _encode());
      _saved(path);
    } on Object catch (e) {
      _notify(DesignerNotice.saveFailed, '$e');
    }
  }

  String _encode() => const JsonEncoder.withIndent('  ').convert(_template.toJson());

  void _saved(String path) {
    filePath = path;
    dirty = false;
    _notify(DesignerNotice.saved, path);
  }

  /// PDF を書き出して、既定のアプリで開く(いまの確認用のデータ・表示の言語で)。
  Future<void> exportPdf() async {
    final name = _template.name.isEmpty ? 'report' : _template.name;
    try {
      final bytes = await renderer.render(
        _template,
        fonts: await loadFonts(),
        data: _template.sampleData,
        language: previewLanguage,
      );
      final path = await files.saveBytesAs(suggestedName: '$name.pdf', bytes: bytes);
      if (path == null) return;
      _notify(DesignerNotice.exported, path);
      await files.openExternal(path);
    } on Object catch (e) {
      _notify(DesignerNotice.exportFailed, '$e');
    }
  }

  Future<void> importLabels() async {
    final path = await files.pickOpen();
    if (path == null) return;
    try {
      final json = jsonDecode(await files.readText(path));
      if (json is! Map) throw const FormatException('object');
      importLabelCatalog(LabelCatalog.fromJson(Map<String, Object?>.from(json)));
    } on FormatException {
      _notify(DesignerNotice.invalidFile, path);
    } on Object catch (e) {
      _notify(DesignerNotice.openFailed, '$e');
    }
  }

  void _notify(DesignerNotice n, [String detail = '']) {
    notice = n;
    noticeDetail = detail;
    notifyListeners();
  }

  static String _pretty(Map<String, Object?> data) =>
      data.isEmpty ? '' : const JsonEncoder.withIndent('  ').convert(data);
}
