import 'package:flutter/material.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';
import 'commit_text_field.dart';
import 'element_panel.dart';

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

EdgeInsets _pad(ScreenDesign d) => EdgeInsets.all(d.gap * 1.5);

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
        SizedBox(height: d.gap),
        // 共通部: ヘッダー部・フッター部の高さ(各ページに同じものを出す帯)
        Row(
          children: [
            Expanded(
              child: NumberField(
                value: vm.template.headerHeightMm,
                label: context.label('page.header_height'),
                onCommit: vm.setHeaderHeight,
              ),
            ),
            SizedBox(width: d.gap),
            Expanded(
              child: NumberField(
                value: vm.template.footerHeightMm,
                label: context.label('page.footer_height'),
                onCommit: vm.setFooterHeight,
              ),
            ),
          ],
        ),
        SizedBox(height: d.gap),
        CommitTextField(
          value: vm.template.printerName,
          label: context.label('page.printer'),
          onCommit: vm.setPrinterName,
        ),
        Padding(
          padding: EdgeInsets.only(top: d.gapS),
          child: Text(context.label('page.printer_note'), style: d.caption),
        ),
        CheckboxListTile(
          key: const ValueKey('page-direct-print'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(context.label('page.direct_print')),
          subtitle: Text(context.label('page.direct_print_note'), style: d.caption),
          value: vm.template.directPrint,
          onChanged: (v) => vm.setDirectPrint(v ?? false),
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
      // データのキー(画面が渡す変数名)。取り込むと、値・表の行・列を、キーから選んで割り当てられる
      Text(context.label('data.keys'), style: d.title),
      SizedBox(height: d.gapS),
      Text(context.label('data.keys_hint'), style: d.caption),
      SizedBox(height: d.gap),
      Wrap(
        spacing: d.gap,
        runSpacing: d.gapS,
        children: [
          ActionButton(action: vm.actImportKeys, labelKey: 'data.import_keys', icon: Icons.upload_file),
          ActionButton(action: vm.actClearKeys, labelKey: 'data.clear_keys', icon: Icons.link_off),
        ],
      ),
      SizedBox(height: d.gap),
      if (vm.dataKeys.isEmpty)
        Text(context.label('data.keys_empty'), style: d.caption)
      else
        for (final k in vm.dataKeys) ...[
          Text(
            '${k.label.isEmpty ? k.path : k.label}  ·  ${k.path}  ·  ${context.label('data.kind.${k.kind.name}')}',
            key: ValueKey('key-${k.path}'),
            style: d.caption,
          ),
          for (final c in k.children)
            Padding(
              padding: EdgeInsets.only(left: d.gap * 2),
              child: Text(
                '${c.label.isEmpty ? c.path : c.label}  ·  ${k.path}.${c.path}  ·  ${context.label('data.kind.${c.kind.name}')}',
                style: d.caption,
              ),
            ),
        ],
      SizedBox(height: d.gap * 2),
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
