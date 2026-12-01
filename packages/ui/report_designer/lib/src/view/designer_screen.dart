import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:report_template/report_template.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../view_model/designer_view_model.dart';
import 'design_canvas.dart';
import 'inspector_panels.dart';

const _kindIcons = <ElementKind, IconData>{
  ElementKind.text: Icons.text_fields,
  ElementKind.label: Icons.label_outline,
  ElementKind.field: Icons.data_object,
  ElementKind.rect: Icons.crop_square,
  ElementKind.line: Icons.horizontal_rule,
  ElementKind.table: Icons.table_chart_outlined,
  ElementKind.barcode: Icons.qr_code_2,
};

const _arrangeIcons = <ArrangeAxis, IconData>{
  ArrangeAxis.left: Icons.align_horizontal_left,
  ArrangeAxis.centerH: Icons.align_horizontal_center,
  ArrangeAxis.right: Icons.align_horizontal_right,
  ArrangeAxis.top: Icons.align_vertical_top,
  ArrangeAxis.middleV: Icons.align_vertical_center,
  ArrangeAxis.bottom: Icons.align_vertical_bottom,
};

/// 帳票作成の画面(上: 操作 / 左: 部品と重なり / 中央: 用紙 / 右: 項目)。状態・処理は [DesignerViewModel] が持つ。
class DesignerScreen extends ScreenView<DesignerViewModel> {
  const DesignerScreen({super.key});

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    return Material(
      color: d.surface,
      child: Column(
        children: [
          const _Toolbar(),
          Divider(height: 1, color: d.line),
          const Expanded(
            child: Row(
              children: [
                SizedBox(width: 210, child: _PalettePanel()),
                Expanded(
                  child: Column(
                    children: [
                      _ViewBar(),
                      Expanded(child: DesignCanvas()),
                    ],
                  ),
                ),
                SizedBox(width: 370, child: InspectorPanel()),
              ],
            ),
          ),
          const _StatusBar(),
        ],
      ),
    );
  }
}

class _Toolbar extends ScreenView<DesignerViewModel> {
  const _Toolbar();

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    Widget a(ViewAction action, String key, IconData icon, {bool filled = false}) =>
        ActionButton(action: action, labelKey: key, icon: icon, filled: filled);
    final name = vm.template.name.isEmpty ? context.label('app.untitled') : vm.template.name;
    return Padding(
      padding: EdgeInsets.all(d.gap),
      child: Wrap(
        spacing: d.gap,
        runSpacing: d.gap,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(context.label('app.title'), style: d.title),
          Text(vm.dirty ? '$name *' : name, style: d.caption),
          a(vm.actNew, 'tool.new', Icons.note_add_outlined),
          a(vm.actNewSample, 'tool.new_sample', Icons.auto_awesome_outlined),
          a(vm.actOpen, 'tool.open', Icons.folder_open),
          a(vm.actSave, 'tool.save', Icons.save_outlined, filled: true),
          a(vm.actSaveAs, 'tool.save_as', Icons.save_as_outlined),
          a(vm.actExport, 'tool.export_pdf', Icons.picture_as_pdf_outlined),
          a(vm.actUndo, 'tool.undo', Icons.undo),
          a(vm.actRedo, 'tool.redo', Icons.redo),
          a(vm.actDuplicate, 'tool.duplicate', Icons.copy),
          a(vm.actFront, 'tool.front', Icons.flip_to_front),
          a(vm.actBack, 'tool.back', Icons.flip_to_back),
          a(vm.actDelete, 'tool.delete', Icons.delete_outline),
          a(vm.actSelectAll, 'tool.select_all', Icons.select_all),
          Text(context.label('arrange.title'), style: d.caption),
          for (final axis in ArrangeAxis.values)
            ActionIconButton(
              key: ValueKey('arrange-${axis.name}'),
              action: vm.actArrange[axis]!,
              tooltipKey: 'arrange.${axis.name}',
              icon: _arrangeIcons[axis]!,
            ),
          Text(context.label('tool.ui_language'), style: d.caption),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'ja', label: Text('日本語')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {vm.uiLanguage},
            onSelectionChanged: (s) => vm.setUiLanguage(s.first),
          ),
        ],
      ),
    );
  }
}

class _PalettePanel extends ScreenView<DesignerViewModel> {
  const _PalettePanel();

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(right: BorderSide(color: d.line))),
      child: ListView(
        padding: EdgeInsets.all(d.gap),
        children: [
          Text(context.label('palette.title'), style: d.title),
          SizedBox(height: d.gap),
          for (final k in ElementKind.values)
            Padding(
              padding: EdgeInsets.only(bottom: d.gapS),
              child: OutlinedButton.icon(
                key: ValueKey('add-${k.name}'),
                icon: Icon(_kindIcons[k], size: 18),
                label: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(context.label('kind.${k.name}')),
                ),
                onPressed: () => vm.addElement(k),
              ),
            ),
          SizedBox(height: d.gap),
          Text(context.label('palette.layers'), style: d.caption),
          for (final e in vm.template.elements)
            ListTile(
              key: ValueKey('layer-${e.id}'),
              dense: true,
              visualDensity: VisualDensity.compact,
              selected: vm.isSelected(e.id),
              selectedTileColor: d.accentSoft,
              contentPadding: EdgeInsets.symmetric(horizontal: d.gapS),
              leading: Icon(_kindIcons[e.kind], size: 16),
              title: Text(_summary(context, e, vm), maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => vm.select(
                e.id,
                additive: HardwareKeyboard.instance.isControlPressed ||
                    HardwareKeyboard.instance.isShiftPressed,
              ),
            ),
        ],
      ),
    );
  }

  String _summary(BuildContext context, ReportElement e, DesignerViewModel vm) {
    final text = switch (e.kind) {
      ElementKind.text => e.text,
      ElementKind.label => e.labelKey.isEmpty ? '' : vm.resolver.label(e.labelKey),
      ElementKind.field => e.binding,
      ElementKind.table => e.rowsBinding,
      _ => '',
    };
    return text.isEmpty ? e.id : '${e.id}  $text';
  }
}

class _ViewBar extends ScreenView<DesignerViewModel> {
  const _ViewBar();

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final pages = vm.pageCount;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: d.gap, vertical: d.gapS),
      child: Wrap(
        spacing: d.gap,
        runSpacing: d.gapS,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(context.label('view.language'), style: d.caption),
          DropdownButton<String>(
            value: vm.languages.contains(vm.previewLanguage) ? vm.previewLanguage : vm.languages.first,
            items: [for (final l in vm.languages) DropdownMenuItem(value: l, child: Text(l))],
            onChanged: (l) => vm.setPreviewLanguage(l ?? 'ja'),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(value: vm.showData, onChanged: vm.setShowData),
              Text(context.label('view.show_data'), style: d.caption),
            ],
          ),
          Text(context.label('view.zoom'), style: d.caption),
          SizedBox(
            width: 160,
            child: Slider(value: vm.zoom, min: 1, max: 8, onChanged: vm.setZoom),
          ),
          if (vm.isContinuationPreview)
            Text(context.label('view.continuation'), style: d.caption),
          if (pages > 1) ...[
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: vm.previewPage > 1 ? () => vm.setPreviewPage(vm.previewPage - 1) : null,
            ),
            Text(
              context.label('view.page_of', args: {'page': vm.previewPage, 'pages': pages}),
              style: d.caption,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: vm.previewPage < pages ? () => vm.setPreviewPage(vm.previewPage + 1) : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBar extends ScreenView<DesignerViewModel> {
  const _StatusBar();

  @override
  Widget buildView(BuildContext context, DesignerViewModel vm, ScreenDesign d) {
    final n = vm.notice;
    if (n == null) return const SizedBox.shrink();
    final failed = n == DesignerNotice.openFailed ||
        n == DesignerNotice.saveFailed ||
        n == DesignerNotice.exportFailed ||
        n == DesignerNotice.invalidFile;
    return Container(
      color: failed ? d.danger.withValues(alpha: 0.12) : d.accentSoft,
      padding: EdgeInsets.symmetric(horizontal: d.gap, vertical: d.gapS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              [context.label('notice.${n.name}'), vm.noticeDetail].where((s) => s.isNotEmpty).join('  '),
              style: d.caption,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 16),
            onPressed: vm.clearNotice,
          ),
        ],
      ),
    );
  }
}

/// [ViewAction] に結び付けたアイコンのボタン(押せるか・押せない理由はツールチップ)。
class ActionIconButton extends StatelessWidget {
  const ActionIconButton({
    super.key,
    required this.action,
    required this.tooltipKey,
    required this.icon,
  });

  final ViewAction action;
  final String tooltipKey;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: action,
    builder: (context, _) => IconButton(
      tooltip: context.label(tooltipKey),
      icon: Icon(icon),
      visualDensity: VisualDensity.compact,
      onPressed: action.canExecute ? action.execute : null,
    ),
  );
}
