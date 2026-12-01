import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:report_view/report_view.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'report_print_view_model.dart';
import 'report_services.dart';

/// 帳票の出力の画面。取得元・保存先・フォントを Provider から受け取って ViewModel を作り、画面(View)に結び付ける。
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = LabelScope.languageOf(context).split('-').first;
    return ScreenBinder<ReportPrintViewModel>(
      create: () => ReportPrintViewModel(
        source: ref.read(reportSourceProvider),
        saver: ref.read(reportPdfSaverProvider),
        loadFonts: ref.read(reportFontsProvider),
        language: language,
      )..reload(),
      // 単体の確認(example)でも、アプリの枠の中でも動くよう、Material を持つ(透明)
      builder: (context, vm, d) => const Material(
        type: MaterialType.transparency,
        child: ReportPrintView(),
      ),
    );
  }
}

/// 帳票の出力の View(状態・処理は [ReportPrintViewModel])。
class ReportPrintView extends ScreenView<ReportPrintViewModel> {
  const ReportPrintView({super.key});

  @override
  Widget buildView(
    BuildContext context,
    ReportPrintViewModel vm,
    ScreenDesign d,
  ) {
    final uiLanguage = LabelScope.languageOf(context);
    return Padding(
      padding: EdgeInsets.all(d.gapL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.label('report.title'), style: d.title),
          SizedBox(height: d.gap),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 260,
                  child: ScreenPanel(
                    titleKey: 'report.list',
                    actions: [
                      ActionButton(
                        action: vm.actReload,
                        labelKey: 'report.reload',
                        icon: Icons.refresh,
                      ),
                    ],
                    child: _List(vm: vm, d: d, uiLanguage: uiLanguage),
                  ),
                ),
                SizedBox(width: d.gap),
                Expanded(child: _Preview(vm: vm, d: d)),
              ],
            ),
          ),
          if (vm.notice != null) _Notice(vm: vm, d: d),
        ],
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.vm, required this.d, required this.uiLanguage});

  final ReportPrintViewModel vm;
  final ScreenDesign d;
  final String uiLanguage;

  @override
  Widget build(BuildContext context) {
    if (vm.reports.isEmpty) {
      return Text(
        context.label(vm.isBusy ? 'report.loading' : 'report.empty'),
        style: d.caption,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in vm.reports)
          ListTile(
            key: ValueKey('report-${r.id}'),
            dense: true,
            selected: r.id == vm.selectedId,
            selectedTileColor: d.accentSoft,
            title: Text(r.name.resolve(uiLanguage.split('-').first)),
            onTap: () => vm.select(r.id),
          ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.vm, required this.d});

  final ReportPrintViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final bundle = vm.bundle;
    final resolver = vm.resolver;
    if (bundle == null || resolver == null) {
      return ScreenPanel(
        child: Text(context.label('report.select'), style: d.caption),
      );
    }
    final pages = vm.pageCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: d.gap,
          runSpacing: d.gapS,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(context.label('report.language'), style: d.caption),
            DropdownButton<String>(
              key: const ValueKey('report-language'),
              value: vm.languages.contains(vm.language)
                  ? vm.language
                  : vm.languages.first,
              items: [
                for (final l in vm.languages)
                  DropdownMenuItem(value: l, child: Text(l)),
              ],
              onChanged: (l) => vm.setLanguage(l ?? 'ja'),
            ),
            Text(context.label('report.zoom'), style: d.caption),
            SizedBox(
              width: 140,
              child: Slider(value: vm.zoom, min: 1, max: 5, onChanged: vm.setZoom),
            ),
            if (pages > 1) ...[
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: vm.page > 1 ? () => vm.setPage(vm.page - 1) : null,
              ),
              Text(
                context.label(
                  'report.page_of',
                  args: {'page': vm.page, 'pages': pages},
                ),
                style: d.caption,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: vm.page < pages ? () => vm.setPage(vm.page + 1) : null,
              ),
            ],
            ActionButton(
              action: vm.actExport,
              labelKey: 'report.export',
              icon: Icons.picture_as_pdf_outlined,
              filled: true,
            ),
          ],
        ),
        SizedBox(height: d.gap),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(color: d.surfaceAlt, borderRadius: d.borderRadius),
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: EdgeInsets.all(d.gapL),
                  child: ReportPageView(
                    template: bundle.template,
                    resolver: resolver,
                    zoom: vm.zoom,
                    page: vm.page,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.vm, required this.d});

  final ReportPrintViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final n = vm.notice!;
    final failed = n != ReportNotice.exported;
    return Container(
      margin: EdgeInsets.only(top: d.gap),
      padding: EdgeInsets.symmetric(horizontal: d.gap, vertical: d.gapS),
      decoration: BoxDecoration(
        color: failed ? d.danger.withValues(alpha: 0.12) : d.accentSoft,
        borderRadius: d.borderRadius,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              [context.label('notice.${n.name}'), vm.noticeDetail]
                  .where((s) => s.isNotEmpty)
                  .join('  '),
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
