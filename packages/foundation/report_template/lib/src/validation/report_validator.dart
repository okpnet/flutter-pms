import 'package:approval_stamp/approval_stamp.dart' show TemplateFormatter;
import 'package:localized_values/localized_values.dart';

import '../barcode/barcode_layout.dart';
import '../data/data_path.dart';
import '../model/data_key.dart';
import '../model/report_element.dart';
import '../model/report_template.dart';
import '../render/report_resolver.dart';

/// 帳票の定義の問題の種類(画面が文字にする。ここでは文字を持たない)。
enum ReportProblemKind {
  /// 要素の id が重複している。
  duplicateId,

  /// ラベルのキーが空・一覧に無い。
  missingLabel,

  /// ラベルの言語が足りない([ReportProblem.detail] = 言語)。
  untranslatedLabel,

  /// 値のパスが空。
  emptyBinding,

  /// サンプルデータに、値のパスが無い。
  unknownPath,

  /// 表に列が無い・行のパスが空。
  incompleteTable,

  /// 大きさが 0 以下。
  badSize,

  /// 印刷できる範囲(余白の内側)をはみ出している。
  outOfPrintArea,

  /// 色の書式が `#RRGGBB` でない。
  badColor,

  /// 要素が、属する部の帯(ヘッダー部・データ部・フッター部)からはみ出している。
  outOfBand,

  /// 表が、ヘッダー部・フッター部にある(表はデータ部だけ)。
  tableNotInBody,

  /// ヘッダー部とフッター部の高さの合計が、データ部を残さない([ReportProblem.elementId] は空)。
  bandsTooTall,

  /// 帳票のデータのキー([ReportTemplate.dataKeys])に無い値のパス・表の行・列を使っている([ReportProblem.detail] = パス)。
  unknownKey,

  /// バーコードのデータが空。
  barcodeEmpty,

  /// バーコードのデータが、その種類で書き込めない([ReportProblem.detail] = データ)。
  barcodeInvalid,

  /// バーコードのデータが、最大文字数を超えている(固定の大きさに収まらず、縮んで描かれる)。
  barcodeTooLong,
}

/// 帳票の定義の問題 1 件。
class ReportProblem {
  const ReportProblem(this.kind, {this.elementId = '', this.detail = ''});

  final ReportProblemKind kind;

  /// 対象の要素の id(帳票全体の問題は空)。
  final String elementId;
  final String detail;

  @override
  String toString() => 'ReportProblem($kind, $elementId, $detail)';
}

/// 帳票の定義を検査する(保存・印刷の前に、デザイナーが問題の一覧を出す)。失敗させず、問題の一覧を返す。
class ReportValidator {
  const ReportValidator();

  static final _color = RegExp(r'^#[0-9A-Fa-f]{6}$');

  /// [languages] は、翻訳の漏れを調べる言語(空なら調べない)。[checkSampleData] が真なら、サンプルデータにパスがあるかも調べる。
  List<ReportProblem> validate(
    ReportTemplate t, {
    List<String> languages = const [],
    bool checkSampleData = true,
  }) {
    final out = <ReportProblem>[];
    final seen = <String>{};
    final labels = t.labelCatalog;
    final m = t.page.marginMm;
    if (t.dataBottomMm - t.dataTopMm < 10) {
      out.add(const ReportProblem(ReportProblemKind.bandsTooTall));
    }
    for (final e in t.elements) {
      if (!seen.add(e.id)) out.add(ReportProblem(ReportProblemKind.duplicateId, elementId: e.id));
      if (e.w <= 0 || e.h <= 0) {
        out.add(ReportProblem(ReportProblemKind.badSize, elementId: e.id));
      }
      if (e.x < m || e.y < m || e.x + e.w > t.page.widthMm - m || e.y + e.h > t.page.heightMm - m) {
        out.add(ReportProblem(ReportProblemKind.outOfPrintArea, elementId: e.id));
      }
      final (bandTop, bandBottom) = switch (e.section) {
        ReportSection.header => (m, t.headerBottomMm),
        ReportSection.footer => (t.footerTopMm, t.page.heightMm - m),
        ReportSection.body => (t.dataTopMm, t.dataBottomMm),
      };
      if (e.y < bandTop - 1e-6 || e.y + e.h > bandBottom + 1e-6) {
        out.add(ReportProblem(ReportProblemKind.outOfBand, elementId: e.id));
      }
      if (e.kind == ElementKind.table && e.section != ReportSection.body) {
        out.add(ReportProblem(ReportProblemKind.tableNotInBody, elementId: e.id));
      }
      for (final c in [e.color, if (e.fill.isNotEmpty) e.fill]) {
        if (!_color.hasMatch(c)) {
          out.add(ReportProblem(ReportProblemKind.badColor, elementId: e.id, detail: c));
        }
      }
      switch (e.kind) {
        case ElementKind.label:
          _label(out, labels, e.id, e.labelKey, languages);
        case ElementKind.field:
          _path(out, t, e.id, e.binding, checkSampleData);
          _key(out, t, e.id, e.binding);
        case ElementKind.text:
          for (final v in const TemplateFormatter().variablesIn(e.text)) {
            if (const {'page', 'pages', 'today', 'now'}.contains(v)) continue;
            _path(out, t, e.id, v, checkSampleData);
            _key(out, t, e.id, v);
          }
        case ElementKind.table:
          if (e.columns.isEmpty || e.rowsBinding.trim().isEmpty) {
            out.add(ReportProblem(ReportProblemKind.incompleteTable, elementId: e.id));
          }
          for (final c in e.columns) {
            if (c.labelKey.isNotEmpty) _label(out, labels, e.id, c.labelKey, languages);
          }
          _tableKeys(out, t, e);
        case ElementKind.barcode:
          for (final v in const TemplateFormatter().variablesIn(e.text)) {
            if (const {'page', 'pages', 'today', 'now'}.contains(v)) continue;
            _path(out, t, e.id, v, checkSampleData);
          }
          if (e.text.trim().isEmpty) {
            out.add(ReportProblem(ReportProblemKind.barcodeEmpty, elementId: e.id));
          } else if (checkSampleData && t.sampleData.isNotEmpty) {
            final data = ReportResolver(template: t, data: t.sampleData).textOf(e);
            if (!BarcodeLayout.isValid(e.barcodeKind, data)) {
              out.add(ReportProblem(ReportProblemKind.barcodeInvalid, elementId: e.id, detail: data));
            } else if (!e.barcodeFit && data.length > e.maxLength) {
              out.add(ReportProblem(ReportProblemKind.barcodeTooLong, elementId: e.id, detail: data));
            }
          }
        case ElementKind.rect:
        case ElementKind.line:
          break;
      }
    }
    return out;
  }

  void _label(
    List<ReportProblem> out,
    LabelCatalog labels,
    String id,
    String key,
    List<String> languages,
  ) {
    if (key.isEmpty || !labels.contains(key)) {
      out.add(ReportProblem(ReportProblemKind.missingLabel, elementId: id, detail: key));
      return;
    }
    for (final l in languages) {
      if (labels.exact(key, l) == null) {
        out.add(ReportProblem(ReportProblemKind.untranslatedLabel, elementId: id, detail: '$key:$l'));
      }
    }
  }

  /// データのキーを決めている帳票は、値のパスがキーの一覧(配列以外)に無いと問題にする(配列の中の `[0]`・`.` の下は、先頭のキーで見る)。
  void _key(List<ReportProblem> out, ReportTemplate t, String id, String path) {
    if (t.dataKeys.isEmpty || path.trim().isEmpty) return;
    final head = path.split(RegExp(r'[.\[]')).first;
    if (!DataKey.scalars(t.dataKeys).any((k) => k.path == path || k.path == head)) {
      out.add(ReportProblem(ReportProblemKind.unknownKey, elementId: id, detail: path));
    }
  }

  /// 表の行(配列のキー)と列(その配列の子のキー)を、キーの一覧と照らす。
  void _tableKeys(List<ReportProblem> out, ReportTemplate t, ReportElement e) {
    if (t.dataKeys.isEmpty || e.rowsBinding.trim().isEmpty) return;
    final rows = DataKey.lists(t.dataKeys).where((k) => k.path == e.rowsBinding);
    if (rows.isEmpty) {
      out.add(ReportProblem(ReportProblemKind.unknownKey, elementId: e.id, detail: e.rowsBinding));
      return;
    }
    final columns = rows.first.children;
    if (columns.isEmpty) return; // 子のキーを決めていない配列は、列を調べない
    for (final c in e.columns) {
      if (c.field.isNotEmpty && !columns.any((k) => k.path == c.field)) {
        out.add(ReportProblem(ReportProblemKind.unknownKey, elementId: e.id, detail: '${e.rowsBinding}.${c.field}'));
      }
    }
  }

  void _path(List<ReportProblem> out, ReportTemplate t, String id, String path, bool check) {
    if (path.trim().isEmpty) {
      out.add(ReportProblem(ReportProblemKind.emptyBinding, elementId: id));
    } else if (check && t.sampleData.isNotEmpty && !DataPath.exists(t.sampleData, path)) {
      out.add(ReportProblem(ReportProblemKind.unknownPath, elementId: id, detail: path));
    }
  }
}
