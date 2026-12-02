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

  /// 「利用できるキー」を取り込んだ(キーの数は detail)。
  keysImported,
}

/// 整列の向き。最初に選んだ要素(基準)に合わせる。
enum ArrangeAxis {
  /// 左端をそろえる。
  left,

  /// 横の中央をそろえる。
  centerH,

  /// 右端をそろえる。
  right,

  /// 上端をそろえる。
  top,

  /// 縦の中央をそろえる。
  middleV,

  /// 下端をそろえる。
  bottom,
}

/// 帳票作成の ViewModel(MVVM の VM)。帳票の定義・選択・表示の状態と、すべての操作を持ち、画面の部品を知らない。
///
/// 変更は不変の [ReportTemplate] を作り直して行い、Undo/Redo(`undo_redo`)に積む。ドラッグ中は途中の値を
/// 積まず([beginGesture] ~ [endGesture])、終わったときに 1 件として積む。ファイルの出し入れは [ReportFiles]、
/// フォントは [loadFonts] を外から受け取る(テストで差し替える)。
///
/// 要素は複数選択できる。**最初に選んだ要素が基準**で、整列はそれに合わせる。編集([updateSelected]・移動・複製・削除・前面/背面)は
/// 選んだすべてに掛かる。大きさの変更([dragResize])は 1 つだけを選んでいるときだけ。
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

  /// 選んだ要素の id(選んだ順。先頭が基準)。
  final List<String> _selectedIds = [];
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
  Map<String, ReportElement> _gestureElements = {};

  ReportTemplate get template => _template;

  /// 選んだ要素の id(選んだ順)。
  List<String> get selectedIds => List.unmodifiable(_selectedIds);

  /// 選んだ要素(選んだ順)。
  List<ReportElement> get selectedElements => [
    for (final id in _selectedIds)
      if (_template.elementById(id) != null) _template.elementById(id)!,
  ];

  bool isSelected(String id) => _selectedIds.contains(id);

  /// 基準の要素の id(最初に選んだもの)。選んでいなければ null。
  String? get anchorId => _selectedIds.isEmpty ? null : _selectedIds.first;

  bool get isMulti => _selectedIds.length > 1;

  /// 1 つだけを選んでいるときの要素(複数・未選択は null)。
  ReportElement? get selected => _selectedIds.length == 1
      ? _template.elementById(_selectedIds.first)
      : null;

  /// 1 つだけを選んでいるときの id。
  String? get selectedId => selected?.id;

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

  int get pageCount =>
      ReportResolver(template: _template, data: _template.sampleData).pageCount;

  // ---- ViewModel の操作(ボタンに結び付ける) ----
  late final actNew = ViewAction.sync(newBlank);
  late final actNewSample = ViewAction.sync(newSample);
  late final actOpen = ViewAction(open);
  late final actSave = ViewAction(save);
  late final actSaveAs = ViewAction(saveAs);
  late final actExport = ViewAction(exportPdf);
  late final actImportLabels = ViewAction(importLabels);
  late final actImportKeys = ViewAction(importDataKeys);
  late final actClearKeys = ViewAction.sync(clearDataKeys, canRun: () => _template.dataKeys.isNotEmpty);
  late final actUndo = ViewAction.sync(undo, canRun: () => canUndo);
  late final actRedo = ViewAction.sync(redo, canRun: () => canRedo);
  late final actDelete = ViewAction.sync(
    deleteSelected,
    canRun: () => _selectedIds.isNotEmpty,
  );
  late final actDuplicate = ViewAction.sync(
    duplicateSelected,
    canRun: () => _selectedIds.isNotEmpty,
  );
  late final actFront = ViewAction.sync(
    () => reorderSelected(toFront: true),
    canRun: () => _selectedIds.isNotEmpty,
  );
  late final actBack = ViewAction.sync(
    () => reorderSelected(toFront: false),
    canRun: () => _selectedIds.isNotEmpty,
  );
  late final actSelectAll = ViewAction.sync(
    selectAll,
    canRun: () => _template.elements.isNotEmpty,
  );

  /// 整列(2 つ以上を選んでいるとき)。
  late final Map<ArrangeAxis, ViewAction> actArrange = {
    for (final a in ArrangeAxis.values)
      a: ViewAction.sync(() => arrange(a), canRun: () => isMulti),
  };

  List<ViewAction> get _actions => [
    actNew,
    actNewSample,
    actOpen,
    actSave,
    actSaveAs,
    actExport,
    actImportLabels,
    actImportKeys,
    actClearKeys,
    actUndo,
    actRedo,
    actDelete,
    actDuplicate,
    actFront,
    actBack,
    actSelectAll,
    ...actArrange.values,
  ];

  @override
  void dispose() {
    for (final a in _actions) {
      a.dispose();
    }
    super.dispose();
  }

  void _refreshActions() {
    for (final a in [
      actUndo,
      actRedo,
      actDelete,
      actDuplicate,
      actFront,
      actBack,
      actSelectAll,
      ...actArrange.values,
    ]) {
      a.refresh();
    }
  }

  // ---- 選択・表示 ----
  /// 選ぶ。[additive] が真なら、いまの選択に足す・外す(Ctrl/Shift + クリック)。[id] が null なら、選択を外す。
  void select(String? id, {bool additive = false}) {
    if (id == null) {
      if (_selectedIds.isEmpty) return;
      _selectedIds.clear();
    } else if (additive) {
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    } else {
      if (_selectedIds.length == 1 && _selectedIds.first == id) return;
      _selectedIds
        ..clear()
        ..add(id);
    }
    _changed(markDirty: false);
  }

  /// すべての要素を選ぶ(重なり順の先頭が基準)。
  void selectAll() {
    _selectedIds
      ..clear()
      ..addAll(_template.elements.map((e) => e.id));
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
    _selectedIds.removeWhere((id) => _template.elementById(id) == null);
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

  double _snap(double v) =>
      snapMm <= 0 ? v : (v / snapMm).roundToDouble() * snapMm;

  /// バーコードを、最大文字数で固定するとき(箱に合わせないとき)は、大きさを計算した値にそろえる。
  /// 1 次元は幅だけ、2 次元は幅・高さが決まる。それ以外の要素・箱に合わせるバーコードは、そのまま。
  static ReportElement normalize(ReportElement e) =>
      BarcodeLayout.normalize(e);

  static double _round(double v) => (v * 100).roundToDouble() / 100;

  /// 大きさを変えられない軸か(最大文字数で固定のバーコード)。
  static bool widthLocked(ReportElement e) =>
      e.kind == ElementKind.barcode && !e.barcodeFit;

  static bool heightLocked(ReportElement e) =>
      e.kind == ElementKind.barcode &&
      !e.barcodeFit &&
      e.barcodeKind.is2D;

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
    final e = normalize(switch (kind) {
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
      ElementKind.barcode => base.copyWith(
        w: 60,
        h: 20,
        text: '{code}',
        fontSize: 8,
      ),
    });
    _selectedIds
      ..clear()
      ..add(id);
    _commit(_template.copyWith(elements: [..._template.elements, e]));
  }

  /// 要素を変える(選んでいる要素でなくてもよい)。
  void update(String id, ReportElement Function(ReportElement e) change) =>
      _updateWhere([id], change);

  /// 選んだすべての要素に同じ変更を掛ける(1 件の Undo)。
  void updateSelected(ReportElement Function(ReportElement e) change) =>
      _updateWhere(_selectedIds.toList(), change);

  void _updateWhere(
    List<String> ids,
    ReportElement Function(ReportElement e) change,
  ) {
    final set = ids.toSet();
    var changed = false;
    final next = [
      for (final e in _template.elements)
        if (set.contains(e.id))
          () {
            changed = true;
            return normalize(change(e));
          }()
        else
          e,
    ];
    if (changed) _commit(_template.copyWith(elements: next));
  }

  /// ラベルの要素のキーを変える。一覧に無いキーは、空の値で一覧に足す(続けて翻訳を入れられる)。
  void setLabelKey(String id, String key) {
    final k = key.trim();
    var labels = _template.labelCatalog;
    if (k.isNotEmpty && !labels.contains(k)) {
      labels = labels.withValue(k, 'ja', '');
    }
    final cur = _template.elementById(id);
    if (cur == null) return;
    _commit(
      _template.copyWith(
        labels: labels,
        elements: [
          for (final e in _template.elements)
            e.id == id ? e.copyWith(labelKey: k) : e,
        ],
      ),
    );
  }

  void deleteSelected() {
    if (_selectedIds.isEmpty) return;
    final gone = _selectedIds.toSet();
    _selectedIds.clear();
    _commit(
      _template.copyWith(
        elements: [
          for (final e in _template.elements)
            if (!gone.contains(e.id)) e,
        ],
      ),
    );
  }

  /// 選んだ要素を複製する(少しずらす。複製したものを選ぶ。基準は元の基準の複製)。
  void duplicateSelected() {
    final src = selectedElements;
    if (src.isEmpty) return;
    var working = _template;
    final copies = <ReportElement>[];
    for (final e in src) {
      final id = working.nextElementId();
      final copy = e.copyWith(id: id, x: e.x + 5, y: e.y + 5);
      copies.add(copy);
      working = working.copyWith(elements: [...working.elements, copy]);
    }
    _selectedIds
      ..clear()
      ..addAll(copies.map((c) => c.id));
    _commit(working);
  }

  void reorderSelected({required bool toFront}) {
    final picked = selectedElements;
    if (picked.isEmpty) return;
    final ids = picked.map((e) => e.id).toSet();
    // 選んだ要素の、いまの重なりの順を保つ
    final ordered = [
      for (final e in _template.elements)
        if (ids.contains(e.id)) e,
    ];
    final rest = [
      for (final e in _template.elements)
        if (!ids.contains(e.id)) e,
    ];
    _commit(
      _template.copyWith(
        elements: toFront ? [...rest, ...ordered] : [...ordered, ...rest],
      ),
    );
  }

  /// 最初に選んだ要素(基準)に合わせて、選んだ要素をそろえる(1 件の Undo)。
  void arrange(ArrangeAxis axis) {
    final els = selectedElements;
    if (els.length < 2) return;
    final a = els.first;
    final ids = {for (final e in els.skip(1)) e.id};
    ReportElement move(ReportElement e) => switch (axis) {
      ArrangeAxis.left => e.copyWith(x: a.x),
      ArrangeAxis.centerH => e.copyWith(x: _round(a.x + a.w / 2 - e.w / 2)),
      ArrangeAxis.right => e.copyWith(x: _round(a.x + a.w - e.w)),
      ArrangeAxis.top => e.copyWith(y: a.y),
      ArrangeAxis.middleV => e.copyWith(y: _round(a.y + a.h / 2 - e.h / 2)),
      ArrangeAxis.bottom => e.copyWith(y: _round(a.y + a.h - e.h)),
    };
    _updateWhere(ids.toList(), move);
  }

  void setPage(PageSetup page) => _commit(_template.copyWith(page: page));

  void setName(String name) => _commit(_template.copyWith(name: name));

  /// 共通部: ヘッダー部の高さ(mm。0 以上)。
  void setHeaderHeight(double mm) =>
      _commit(_template.copyWith(headerHeightMm: mm < 0 ? 0 : mm));

  /// 共通部: フッター部の高さ(mm。0 以上)。
  void setFooterHeight(double mm) =>
      _commit(_template.copyWith(footerHeightMm: mm < 0 ? 0 : mm));

  /// 共通部: ダイレクト印刷のプリンタ(空は指定なし。アプリの指定が優先する)。
  void setPrinterName(String name) =>
      _commit(_template.copyWith(printerName: name.trim()));

  /// 共通部: 即時印刷(台帳の「印刷」ボタンで、ダイアログを出さずにダイレクト印刷する)。
  void setDirectPrint(bool value) => _commit(_template.copyWith(directPrint: value));

  /// 2 ページ目以降を見ているとき、配置の編集はできない(表の続きのプレビュー)。
  bool get isContinuationPreview => previewPage > 1;

  // ---- ドラッグ(途中の値は積まず、終わったときに 1 件として積む) ----
  /// ドラッグを始める。[id] が選んだ要素に入っていなければ、それだけを選ぶ(入っていれば、選んだ全部が一緒に動く)。
  void beginGesture(String id) {
    if (!_selectedIds.contains(id)) {
      _selectedIds
        ..clear()
        ..add(id);
    }
    _gestureStart = _template;
    _gestureElements = {for (final e in selectedElements) e.id: e};
    notifyListeners();
  }

  /// 開始位置からの移動量(mm)で動かす。基準の要素の位置を丸め、同じだけ全部を動かす。
  void dragMove(double dxMm, double dyMm) {
    if (_gestureElements.isEmpty) return;
    final anchor = _gestureElements[_selectedIds.first] ?? _gestureElements.values.first;
    final dx = _snap(anchor.x + dxMm) - anchor.x;
    final dy = _snap(anchor.y + dyMm) - anchor.y;
    _live({
      for (final e in _gestureElements.values)
        e.id: e.copyWith(x: e.x + dx, y: e.y + dy),
    });
  }

  /// 開始の大きさからの変化量(mm)で大きさを変える(1 つだけを選んでいるとき)。
  void dragResize(double dwMm, double dhMm) {
    if (_gestureElements.length != 1) return;
    final start = _gestureElements.values.single;
    final w = _snap(start.w + dwMm);
    final h = _snap(start.h + dhMm);
    _live({
      start.id: normalize(start.copyWith(w: w < 1 ? 1 : w, h: h < 0.2 ? 0.2 : h)),
    });
  }

  void _live(Map<String, ReportElement> next) {
    _template = _template.copyWith(
      elements: [for (final e in _template.elements) next[e.id] ?? e],
    );
    _changed();
  }

  void endGesture() {
    final start = _gestureStart;
    _gestureStart = null;
    _gestureElements = {};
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
  void setLabel(String key, String language, String text) => _commit(
    _template.copyWith(
      labels: _template.labelCatalog.withValue(key, language, text),
    ),
  );

  /// キーを足す。空・既にあるときは何もしない。足したら true。
  bool addLabelKey(String key) {
    final k = key.trim();
    if (k.isEmpty || _template.labelCatalog.contains(k)) return false;
    _commit(
      _template.copyWith(labels: _template.labelCatalog.withValue(k, 'ja', '')),
    );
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

  // ---- データのキー(画面が渡す変数名) ----
  /// この帳票に差し込めるキー。空のときは、キーを決めない(値のパスを自由に書く)。
  List<DataKey> get dataKeys => _template.dataKeys;

  /// 「利用できるキー」のファイル(画面が書き出した JSON。キー + 確認用のデータ)を取り込む。
  /// 取り込むと、値のパス・表の行・列を、キーから選んで割り当てられる(検査が、一覧に無いパスを知らせる)。
  Future<void> importDataKeys() async {
    final path = await files.pickOpen();
    if (path == null) return;
    try {
      final json = jsonDecode(await files.readText(path));
      if (json is! Map) throw const FormatException('object');
      final catalog = DataKeyCatalog.fromJson(Map<String, Object?>.from(json));
      if (catalog.keys.isEmpty) throw const FormatException('no keys');
      setDataKeys(catalog.keys, sampleData: catalog.sampleData);
    } on FormatException {
      _notify(DesignerNotice.invalidFile, path);
    } on Object catch (e) {
      _notify(DesignerNotice.openFailed, '$e');
    }
  }

  /// キーを設定する(確認用のデータがあれば、それも入れ替える。1 件の Undo)。
  void setDataKeys(List<DataKey> keys, {Map<String, Object?> sampleData = const {}}) {
    final next = _template.copyWith(
      dataKeys: keys,
      sampleData: sampleData.isEmpty ? null : sampleData,
    );
    _commit(next);
    _dataText = _pretty(next.sampleData);
    _dataInvalid = false;
    notice = DesignerNotice.keysImported;
    noticeDetail = '${keys.length}';
    notifyListeners();
  }

  /// キーを外す(値のパスを自由に書く状態へ戻す。要素の割り当ては変えない)。
  void clearDataKeys() => _commit(_template.copyWith(dataKeys: const []));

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
    _selectedIds.clear();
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
      _reset(
        ReportTemplate.fromJson(Map<String, Object?>.from(json)),
        path: path,
      );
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
      final path = await files.saveTextAs(
        suggestedName: '$name.json',
        text: _encode(),
      );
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

  String _encode() =>
      const JsonEncoder.withIndent('  ').convert(_template.toJson());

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
      final path = await files.saveBytesAs(
        suggestedName: '$name.pdf',
        bytes: bytes,
      );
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
      importLabelCatalog(
        LabelCatalog.fromJson(Map<String, Object?>.from(json)),
      );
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

  static String _pretty(Map<String, Object?> data) => data.isEmpty
      ? ''
      : const JsonEncoder.withIndent('  ').convert(data);
}
