import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';
import 'commit_text_field.dart';

/// 入力欄の右に、キーから選ぶボタンを付ける(キーが無い・複数選択のときは付けない)。
/// 選ぶと [onPick] にキーのパスを渡す。表示は「表示名 (パス)」。
Widget _withKeyPicker(
  BuildContext context,
  Widget field,
  List<DataKey> options,
  ValueChanged<String> onPick, {
  required bool enabled,
}) {
  if (options.isEmpty) return field;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: field),
      PopupMenuButton<String>(
        key: const ValueKey('pickKey'),
        tooltip: context.label('f.pick_key'),
        enabled: enabled,
        icon: const Icon(Icons.key_outlined, size: 20),
        onSelected: onPick,
        itemBuilder: (_) => [
          for (final k in options)
            PopupMenuItem<String>(
              value: k.path,
              child: Text(k.label.isEmpty ? k.path : '${k.label} (${k.path})'),
            ),
        ],
      ),
    ],
  );
}

Widget _pair(Widget a, Widget b, ScreenDesign d) => Row(
  children: [
    Expanded(child: a),
    SizedBox(width: d.gap),
    Expanded(child: b),
  ],
);

EdgeInsets _pad(ScreenDesign d) => EdgeInsets.all(d.gap * 1.5);

bool _hasFont(ReportElement e) => switch (e.kind) {
  ElementKind.text ||
  ElementKind.label ||
  ElementKind.field ||
  ElementKind.table ||
  ElementKind.barcode => true,
  ElementKind.rect || ElementKind.line => false,
};

/// 選んだ要素の項目(種類ごとに出す項目が変わる)。
///
/// **複数を選んでいるとき**: 共通の項目(位置・大きさ・色・塗り・枠、文字の項目は全部が文字を持つとき)は、選んだ全部に掛かる。
/// 種類ごとの項目(文字・キー・パス・書式・表の列・バーコードの設定)は、**読み取り専用**で、基準(最初に選んだ要素)の値を出す。
/// 最大文字数で固定のバーコードの大きさ(幅・2 次元は高さも)は、計算で決まるので読み取り専用。
class ElementPanel extends ScreenView<DesignerViewModel> {
  const ElementPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final els = vm.selectedElements;
    if (els.isEmpty) {
      return Padding(
        padding: _pad(d),
        child: Text(context.label('inspector.none'), style: d.caption),
      );
    }
    final e = els.first; // 基準(1 つのときはその要素)
    final multi = els.length > 1;
    void set(ReportElement Function(ReportElement) f) => vm.updateSelected(f);
    final allFont = els.every(_hasFont);
    final wLocked = els.any(DesignerViewModel.widthLocked);
    final hLocked = els.any(DesignerViewModel.heightLocked);
    final gap = SizedBox(height: d.gap);
    final keys = vm.template.labelCatalog.keys.toList();
    final isText =
        e.kind == ElementKind.text ||
        e.kind == ElementKind.label ||
        e.kind == ElementKind.field;
    return ListView(
      key: ValueKey('element-${els.map((x) => x.id).join(',')}'),
      padding: _pad(d),
      children: [
        Text(
          multi
              ? context.label(
                  'inspector.multi',
                  args: {'count': els.length, 'anchor': e.id},
                )
              : '${e.id}  ·  ${context.label('kind.${e.kind.name}')}',
          style: d.title,
        ),
        if (multi)
          Padding(
            padding: EdgeInsets.only(top: d.gapS),
            child: Text(context.label('inspector.multi_note'), style: d.caption),
          ),
        SizedBox(height: multi ? d.gap * 2 : d.gap),
        // 属する部(表は、データ部だけ)
        DropdownButtonFormField<ReportSection>(
          key: ValueKey('section-${els.map((x) => '${x.id}${x.section.name}').join(',')}'),
          initialValue: e.section,
          decoration: InputDecoration(
            labelText: context.label('f.section'),
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final s in els.any((x) => x.kind == ElementKind.table)
                ? const [ReportSection.body]
                : ReportSection.values)
              DropdownMenuItem(
                value: s,
                child: Text(context.label('section.${s.name}')),
              ),
          ],
          onChanged: (v) => set((x) => x.copyWith(section: v ?? ReportSection.body)),
        ),
        gap,
        _pair(
          NumberField(
            value: e.x,
            label: context.label('f.x'),
            onCommit: (v) => set((x) => x.copyWith(x: v)),
          ),
          NumberField(
            value: e.y,
            label: context.label('f.y'),
            onCommit: (v) => set((x) => x.copyWith(y: v)),
          ),
          d,
        ),
        gap,
        _pair(
          NumberField(
            value: e.w,
            label: context.label('f.w'),
            readOnly: wLocked,
            onCommit: (v) => set((x) => x.copyWith(w: v)),
          ),
          NumberField(
            value: e.h,
            label: context.label('f.h'),
            readOnly: hLocked,
            onCommit: (v) => set((x) => x.copyWith(h: v)),
          ),
          d,
        ),
        if (wLocked)
          Padding(
            padding: EdgeInsets.only(top: d.gapS),
            child: Text(context.label('barcode.size_locked'), style: d.caption),
          ),
        gap,
        if (e.kind == ElementKind.text) ...[
          CommitTextField(
            value: e.text,
            label: context.label('f.text'),
            minLines: 2,
            maxLines: 5,
            readOnly: multi,
            onCommit: (v) => set((x) => x.copyWith(text: v)),
          ),
          gap,
        ],
        if (e.kind == ElementKind.label) ...[
          CommitTextField(
            value: e.labelKey,
            label: context.label('f.label_key'),
            readOnly: multi,
            onCommit: (v) => vm.setLabelKey(e.id, v),
          ),
          if (keys.isNotEmpty && !multi)
            Padding(
              padding: EdgeInsets.only(top: d.gapS),
              child: Wrap(
                spacing: d.gapS,
                runSpacing: d.gapS,
                children: [
                  for (final k in keys)
                    ActionChip(
                      label: Text(k, style: d.caption),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => vm.setLabelKey(e.id, k),
                    ),
                ],
              ),
            ),
          gap,
        ],
        if (e.kind == ElementKind.field) ...[
          _withKeyPicker(
            context,
            CommitTextField(
              value: e.binding,
              label: context.label('f.binding'),
              readOnly: multi,
              onCommit: (v) => set((x) => x.copyWith(binding: v.trim())),
            ),
            DataKey.scalars(vm.dataKeys),
            (path) => set((x) => x.copyWith(binding: path)),
            enabled: !multi,
          ),
          gap,
          CommitTextField(
            value: e.format,
            label: context.label('f.format'),
            readOnly: multi,
            onCommit: (v) => set((x) => x.copyWith(format: v.trim())),
          ),
          gap,
        ],
        if (e.kind == ElementKind.barcode) ..._barcodeFields(context, e, d, multi, set),
        if (allFont && (isText || e.kind == ElementKind.barcode)) ...[
          _pair(
            NumberField(
              value: e.fontSize,
              label: context.label('f.font_size'),
              onCommit: (v) => set((x) => x.copyWith(fontSize: v < 1 ? 1 : v)),
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(context.label('f.bold')),
              value: e.bold,
              onChanged: (v) => set((x) => x.copyWith(bold: v ?? false)),
            ),
            d,
          ),
          gap,
          AlignButtons(
            value: e.align,
            onChanged: (a) => set((x) => x.copyWith(align: a)),
          ),
          gap,
        ],
        if (e.kind == ElementKind.table)
          ..._tableFields(context, vm, e, d, multi, set),
        _pair(
          CommitTextField(
            value: e.color,
            label: context.label('f.color'),
            onCommit: (v) => set((x) => x.copyWith(color: v.trim())),
          ),
          CommitTextField(
            value: e.fill,
            label: context.label('f.fill'),
            onCommit: (v) => set((x) => x.copyWith(fill: v.trim())),
          ),
          d,
        ),
        gap,
        NumberField(
          value: e.borderWidth,
          label: context.label('f.border'),
          onCommit: (v) => set((x) => x.copyWith(borderWidth: v < 0 ? 0 : v)),
        ),
      ],
    );
  }

  List<Widget> _barcodeFields(
    BuildContext context,
    ReportElement e,
    ScreenDesign d,
    bool multi,
    void Function(ReportElement Function(ReportElement)) set,
  ) {
    final gap = SizedBox(height: d.gap);
    return [
      DropdownButtonFormField<BarcodeKind>(
        key: ValueKey('barcode-type-${e.id}-${e.barcodeType}'),
        initialValue: e.barcodeKind,
        decoration: InputDecoration(
          labelText: context.label('f.barcode_type'),
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final k in BarcodeKind.values)
            DropdownMenuItem(
              value: k,
              child: Text(context.label('barcode.type.${k.name}')),
            ),
        ],
        onChanged: multi
            ? null
            : (k) => set((x) => x.copyWith(barcodeType: (k ?? BarcodeKind.code128).name)),
      ),
      gap,
      CommitTextField(
        value: e.text,
        label: context.label('f.barcode_data'),
        readOnly: multi,
        onCommit: (v) => set((x) => x.copyWith(text: v)),
      ),
      gap,
      SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(context.label('f.barcode_fit')),
        subtitle: Text(
          context.label(e.barcodeFit ? 'barcode.fit_on' : 'barcode.fit_off'),
          style: d.caption,
        ),
        value: e.barcodeFit,
        onChanged: multi ? null : (v) => set((x) => x.copyWith(barcodeFit: v)),
      ),
      if (!e.barcodeFit) ...[
        _pair(
          NumberField(
            value: e.maxLength.toDouble(),
            label: context.label('f.max_length'),
            readOnly: multi,
            onCommit: (v) => set((x) => x.copyWith(maxLength: v.round().clamp(1, 500))),
          ),
          NumberField(
            value: e.moduleWidthMm,
            label: context.label('f.module_width'),
            readOnly: multi,
            onCommit: (v) => set((x) => x.copyWith(moduleWidthMm: v < 0.1 ? 0.1 : v)),
          ),
          d,
        ),
        gap,
      ],
      CheckboxListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(context.label('f.barcode_text')),
        value: e.showText,
        onChanged: multi ? null : (v) => set((x) => x.copyWith(showText: v ?? true)),
      ),
      gap,
    ];
  }

  List<Widget> _tableFields(
    BuildContext context,
    DesignerViewModel vm,
    ReportElement e,
    ScreenDesign d,
    bool multi,
    void Function(ReportElement Function(ReportElement)) set,
  ) {
    final gap = SizedBox(height: d.gap);
    void setColumn(int i, TableColumn c) => set(
      (x) => x.copyWith(
        columns: [
          for (var j = 0; j < x.columns.length; j++) j == i ? c : x.columns[j],
        ],
      ),
    );
    return [
      _withKeyPicker(
        context,
        CommitTextField(
          value: e.rowsBinding,
          label: context.label('f.rows_binding'),
          readOnly: multi,
          onCommit: (v) => set((x) => x.copyWith(rowsBinding: v.trim())),
        ),
        DataKey.lists(vm.dataKeys),
        (path) => set((x) => x.copyWith(rowsBinding: path)),
        enabled: !multi,
      ),
      gap,
      _pair(
        NumberField(
          value: e.rowHeight,
          label: context.label('f.row_height'),
          readOnly: multi,
          onCommit: (v) => set((x) => x.copyWith(rowHeight: v < 1 ? 1 : v)),
        ),
        NumberField(
          value: e.fontSize,
          label: context.label('f.font_size'),
          onCommit: (v) => set((x) => x.copyWith(fontSize: v < 1 ? 1 : v)),
        ),
        d,
      ),
      gap,
      CommitTextField(
        value: e.headerFill,
        label: context.label('f.header_fill'),
        readOnly: multi,
        onCommit: (v) => set((x) => x.copyWith(headerFill: v.trim())),
      ),
      gap,
      Row(
        children: [
          Expanded(child: Text(context.label('f.columns'), style: d.title)),
          if (!multi)
            TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.label('f.add_column')),
              onPressed: () => set(
                (x) => x.copyWith(columns: [...x.columns, const TableColumn()]),
              ),
            ),
        ],
      ),
      for (var i = 0; i < e.columns.length; i++)
        Container(
          key: ValueKey('col-${e.id}-$i'),
          margin: EdgeInsets.only(bottom: d.gap),
          padding: EdgeInsets.all(d.gap),
          decoration: d.panelDecoration(color: d.surfaceAlt),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: CommitTextField(
                      value: e.columns[i].labelKey,
                      label: context.label('f.col_label'),
                      readOnly: multi,
                      onCommit: (v) {
                        final k = v.trim();
                        if (k.isNotEmpty) vm.addLabelKey(k);
                        setColumn(i, e.columns[i].copyWith(labelKey: k));
                      },
                    ),
                  ),
                  if (!multi)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => set(
                        (x) => x.copyWith(
                          columns: [
                            for (var j = 0; j < x.columns.length; j++)
                              if (j != i) x.columns[j],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: d.gap),
              _pair(
                _withKeyPicker(
                  context,
                  CommitTextField(
                    value: e.columns[i].field,
                    label: context.label('f.col_field'),
                    readOnly: multi,
                    onCommit: (v) => setColumn(i, e.columns[i].copyWith(field: v.trim())),
                  ),
                  DataKey.columnsOf(vm.dataKeys, e.rowsBinding),
                  (path) => setColumn(i, e.columns[i].copyWith(field: path)),
                  enabled: !multi,
                ),
                NumberField(
                  value: e.columns[i].widthMm,
                  label: context.label('f.col_width'),
                  readOnly: multi,
                  onCommit: (v) => setColumn(i, e.columns[i].copyWith(widthMm: v < 1 ? 1 : v)),
                ),
                d,
              ),
              SizedBox(height: d.gap),
              CommitTextField(
                value: e.columns[i].format,
                label: context.label('f.col_format'),
                readOnly: multi,
                onCommit: (v) => setColumn(i, e.columns[i].copyWith(format: v.trim())),
              ),
              SizedBox(height: d.gap),
              AlignButtons(
                value: e.columns[i].align,
                enabled: !multi,
                onChanged: (a) => setColumn(i, e.columns[i].copyWith(align: a)),
              ),
            ],
          ),
        ),
    ];
  }
}

/// 文字の位置(左・中央・右)の選択。
class AlignButtons extends StatelessWidget {
  const AlignButtons({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final TextAlignment value;
  final ValueChanged<TextAlignment> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SegmentedButton<TextAlignment>(
    showSelectedIcon: false,
    segments: [
      for (final a in TextAlignment.values)
        ButtonSegment(
          value: a,
          enabled: enabled,
          label: Text(context.label('align.${a.name}')),
        ),
    ],
    selected: {value},
    onSelectionChanged: enabled ? (s) => onChanged(s.first) : null,
  );
}
