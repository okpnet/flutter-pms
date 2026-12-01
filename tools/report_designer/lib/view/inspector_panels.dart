import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';
import 'commit_text_field.dart';

/// 右側の入れ物(要素・用紙・ラベル・データ・検査のタブ)。
class InspectorPanel extends ScreenView<DesignerViewModel> {
  const InspectorPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final tabs = ['tab.element', 'tab.page', 'tab.labels', 'tab.data', 'tab.problems'];
    return DefaultTabController(
      length: tabs.length,
      child: Material(
        color: d.surface,
        shape: Border(left: BorderSide(color: d.line)),
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabs: [
                for (final k in tabs)
                  Tab(
                    child: k == 'tab.problems' && vm.problems.isNotEmpty
                        ? Badge(
                            label: Text('${vm.problems.length}'),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: LabelText(k),
                            ),
                          )
                        : LabelText(k),
                  ),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: [ElementPanel(), PagePanel(), LabelsPanel(), DataPanel(), ProblemsPanel()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _pair(Widget a, Widget b, ScreenDesign d) => Row(
  children: [
    Expanded(child: a),
    SizedBox(width: d.gap),
    Expanded(child: b),
  ],
);

EdgeInsets _pad(ScreenDesign d) => EdgeInsets.all(d.gap * 1.5);

/// 選んだ要素の項目(種類ごとに出す項目が変わる)。
class ElementPanel extends ScreenView<DesignerViewModel> {
  const ElementPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final e = vm.selected;
    if (e == null) {
      return Padding(
        padding: _pad(d),
        child: Text(context.label('inspector.none'), style: d.caption),
      );
    }
    void set(ReportElement Function(ReportElement) f) => vm.update(e.id, f);
    final isText = e.kind == ElementKind.text || e.kind == ElementKind.label || e.kind == ElementKind.field;
    final gap = SizedBox(height: d.gap);
    final keys = vm.template.labelCatalog.keys.toList();
    return ListView(
      key: ValueKey('element-${e.id}'),
      padding: _pad(d),
      children: [
        Text('${e.id}  ·  ${context.label('kind.${e.kind.name}')}', style: d.title),
        gap,
        _pair(
          NumberField(value: e.x, label: context.label('f.x'), onCommit: (v) => set((x) => x.copyWith(x: v))),
          NumberField(value: e.y, label: context.label('f.y'), onCommit: (v) => set((x) => x.copyWith(y: v))),
          d,
        ),
        gap,
        _pair(
          NumberField(value: e.w, label: context.label('f.w'), onCommit: (v) => set((x) => x.copyWith(w: v))),
          NumberField(value: e.h, label: context.label('f.h'), onCommit: (v) => set((x) => x.copyWith(h: v))),
          d,
        ),
        gap,
        if (e.kind == ElementKind.text) ...[
          CommitTextField(
            value: e.text,
            label: context.label('f.text'),
            minLines: 2,
            maxLines: 5,
            onCommit: (v) => set((x) => x.copyWith(text: v)),
          ),
          gap,
        ],
        if (e.kind == ElementKind.label) ...[
          CommitTextField(
            value: e.labelKey,
            label: context.label('f.label_key'),
            onCommit: (v) => vm.setLabelKey(e.id, v),
          ),
          if (keys.isNotEmpty)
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
          CommitTextField(
            value: e.binding,
            label: context.label('f.binding'),
            onCommit: (v) => set((x) => x.copyWith(binding: v.trim())),
          ),
          gap,
          CommitTextField(
            value: e.format,
            label: context.label('f.format'),
            onCommit: (v) => set((x) => x.copyWith(format: v.trim())),
          ),
          gap,
        ],
        if (isText) ...[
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
          _AlignButtons(value: e.align, onChanged: (a) => set((x) => x.copyWith(align: a))),
          gap,
        ],
        if (e.kind == ElementKind.table) ..._tableFields(context, vm, e, d, set),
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

  List<Widget> _tableFields(
    BuildContext context,
    DesignerViewModel vm,
    ReportElement e,
    ScreenDesign d,
    void Function(ReportElement Function(ReportElement)) set,
  ) {
    final gap = SizedBox(height: d.gap);
    void setColumn(int i, TableColumn c) => set(
      (x) => x.copyWith(columns: [for (var j = 0; j < x.columns.length; j++) j == i ? c : x.columns[j]]),
    );
    return [
      CommitTextField(
        value: e.rowsBinding,
        label: context.label('f.rows_binding'),
        onCommit: (v) => set((x) => x.copyWith(rowsBinding: v.trim())),
      ),
      gap,
      _pair(
        NumberField(
          value: e.rowHeight,
          label: context.label('f.row_height'),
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
        onCommit: (v) => set((x) => x.copyWith(headerFill: v.trim())),
      ),
      gap,
      Row(
        children: [
          Expanded(child: Text(context.label('f.columns'), style: d.title)),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: Text(context.label('f.add_column')),
            onPressed: () => set((x) => x.copyWith(columns: [...x.columns, const TableColumn()])),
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
                      onCommit: (v) {
                        final k = v.trim();
                        if (k.isNotEmpty) vm.addLabelKey(k);
                        setColumn(i, e.columns[i].copyWith(labelKey: k));
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => set(
                      (x) => x.copyWith(columns: [
                        for (var j = 0; j < x.columns.length; j++)
                          if (j != i) x.columns[j],
                      ]),
                    ),
                  ),
                ],
              ),
              SizedBox(height: d.gap),
              _pair(
                CommitTextField(
                  value: e.columns[i].field,
                  label: context.label('f.col_field'),
                  onCommit: (v) => setColumn(i, e.columns[i].copyWith(field: v.trim())),
                ),
                NumberField(
                  value: e.columns[i].widthMm,
                  label: context.label('f.col_width'),
                  onCommit: (v) => setColumn(i, e.columns[i].copyWith(widthMm: v < 1 ? 1 : v)),
                ),
                d,
              ),
              SizedBox(height: d.gap),
              CommitTextField(
                value: e.columns[i].format,
                label: context.label('f.col_format'),
                onCommit: (v) => setColumn(i, e.columns[i].copyWith(format: v.trim())),
              ),
              SizedBox(height: d.gap),
              _AlignButtons(
                value: e.columns[i].align,
                onChanged: (a) => setColumn(i, e.columns[i].copyWith(align: a)),
              ),
            ],
          ),
        ),
    ];
  }
}

class _AlignButtons extends StatelessWidget {
  const _AlignButtons({required this.value, required this.onChanged});

  final TextAlignment value;
  final ValueChanged<TextAlignment> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<TextAlignment>(
    showSelectedIcon: false,
    segments: [
      for (final a in TextAlignment.values)
        ButtonSegment(value: a, label: Text(context.label('align.${a.name}'))),
    ],
    selected: {value},
    onSelectionChanged: (s) => onChanged(s.first),
  );
}

/// 用紙(名前・用紙・向き・余白)。
class PagePanel extends ScreenView<DesignerViewModel> {
  const PagePanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final page = vm.template.page;
    return ListView(
      padding: _pad(d),
      children: [
        CommitTextField(
          value: vm.template.name,
          label: context.label('f.name'),
          onCommit: vm.setName,
        ),
        SizedBox(height: d.gap),
        DropdownButtonFormField<PaperSize>(
          initialValue: page.paper,
          decoration: InputDecoration(
            labelText: context.label('page.paper'),
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final p in PaperSize.values)
              DropdownMenuItem(value: p, child: Text(p.name.toUpperCase())),
          ],
          onChanged: (p) => vm.setPage(page.copyWith(paper: p)),
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(context.label('page.landscape')),
          value: page.landscape,
          onChanged: (v) => vm.setPage(page.copyWith(landscape: v ?? false)),
        ),
        NumberField(
          value: page.marginMm,
          label: context.label('page.margin'),
          onCommit: (v) => vm.setPage(page.copyWith(marginMm: v < 0 ? 0 : v)),
        ),
      ],
    );
  }
}

/// 固定ラベル(キー × 言語)。翻訳の漏れは枠の色で示す。
class LabelsPanel extends ScreenView<DesignerViewModel> {
  const LabelsPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final catalog = vm.template.labelCatalog;
    final langs = vm.languages;
    return ListView(
      padding: _pad(d),
      children: [
        _AddField(
          label: context.label('labels.add_key'),
          onAdd: (s) => vm.addLabelKey(s),
        ),
        SizedBox(height: d.gap),
        _AddField(
          label: context.label('labels.language_code'),
          buttonLabel: context.label('labels.add_language'),
          onAdd: (s) {
            vm.addLanguage(s);
            return true;
          },
        ),
        SizedBox(height: d.gap),
        Align(
          alignment: Alignment.centerLeft,
          child: ActionButton(action: vm.actImportLabels, labelKey: 'labels.import', icon: Icons.upload_file),
        ),
        SizedBox(height: d.gap),
        if (catalog.keys.isEmpty) Text(context.label('labels.empty'), style: d.caption),
        for (final key in catalog.keys)
          Container(
            key: ValueKey('label-$key'),
            margin: EdgeInsets.only(bottom: d.gap),
            padding: EdgeInsets.all(d.gap),
            decoration: d.panelDecoration(color: d.surfaceAlt),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CommitTextField(
                        value: key,
                        label: context.label('labels.key'),
                        onCommit: (v) => vm.renameLabelKey(key, v),
                      ),
                    ),
                    IconButton(
                      tooltip: context.label('labels.remove'),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => vm.removeLabelKey(key),
                    ),
                  ],
                ),
                for (final l in langs) ...[
                  SizedBox(height: d.gap),
                  CommitTextField(
                    key: ValueKey('label-$key-$l'),
                    value: catalog.exact(key, l) ?? '',
                    label: l,
                    error: catalog.exact(key, l) == null ? context.label('labels.missing') : null,
                    onCommit: (v) => vm.setLabel(key, l, v),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _AddField extends StatefulWidget {
  const _AddField({required this.label, required this.onAdd, this.buttonLabel});

  final String label;
  final String? buttonLabel;
  final bool Function(String) onAdd;

  @override
  State<_AddField> createState() => _AddFieldState();
}

class _AddFieldState extends State<_AddField> {
  final _controller = TextEditingController();

  void _add() {
    if (widget.onAdd(_controller.text)) _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _controller,
          decoration: InputDecoration(labelText: widget.label, isDense: true, border: const OutlineInputBorder()),
          onSubmitted: (_) => _add(),
        ),
      ),
      IconButton(
        tooltip: widget.buttonLabel ?? widget.label,
        icon: const Icon(Icons.add),
        onPressed: _add,
      ),
    ],
  );
}

/// 確認用のデータ(JSON)。
class DataPanel extends ScreenView<DesignerViewModel> {
  const DataPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) => ListView(
    padding: _pad(d),
    children: [
      Text(context.label('data.hint'), style: d.caption),
      SizedBox(height: d.gap),
      CommitTextField(
        value: vm.dataText,
        label: context.label('data.sample'),
        minLines: 14,
        maxLines: 40,
        error: vm.dataInvalid ? context.label('data.invalid') : null,
        onCommit: vm.setSampleDataText,
      ),
    ],
  );
}

/// 検査の結果(問題の一覧。押すと、その要素を選ぶ)。
class ProblemsPanel extends ScreenView<DesignerViewModel> {
  const ProblemsPanel({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    if (vm.problems.isEmpty) {
      return Padding(
        padding: _pad(d),
        child: Text(context.label('problems.none'), style: d.caption),
      );
    }
    return ListView(
      children: [
        for (final p in vm.problems)
          ListTile(
            dense: true,
            leading: Icon(Icons.warning_amber, color: d.danger, size: 20),
            title: Text(context.label('problem.${p.kind.name}')),
            subtitle: Text([p.elementId, p.detail].where((s) => s.isNotEmpty).join('  ')),
            onTap: p.elementId.isEmpty ? null : () => vm.select(p.elementId),
          ),
      ],
    );
  }
}
