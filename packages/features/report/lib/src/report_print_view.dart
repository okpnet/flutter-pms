import 'package:app_shell/app_shell.dart' show ScreenScaffold;
import 'package:feature_shared/feature_shared.dart' show entityReportStoreKey;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:report_view/report_view.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import '../report_api.dart'
    show
        reportActionPrint,
        reportActionQuery,
        reportKindQuery,
        reportKindRecord,
        reportParamPrefix;
import 'report_print_view_model.dart';
import 'report_services.dart';

/// 帳票の出力の画面。取得元・保存先・印刷・フォントを Provider から受け取って ViewModel を作り、画面(View)に結び付ける。
class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = LabelScope.languageOf(context).split('-').first;
    // 画面から渡された条件(`path` = 画面のアクセスパス・`id` = 使うレポート・`p.キー` = 画面の検索条件など)
    var query = const <String, String>{};
    try {
      query = GoRouterState.of(context).uri.queryParameters;
    } on Object {
      // ルートの外(単体の組み立て)では、条件なし
    }
    final path = (query['path'] ?? '').isEmpty ? null : query['path'];
    final record = query[reportKindQuery] == reportKindRecord;
    // 利用者の選択の記憶・標準の探索は、画面と種類ごと
    final memoryKey = path == null
        ? null
        : entityReportStoreKey(path, record: record);
    final params = {
      for (final e in query.entries)
        if (e.key.startsWith(reportParamPrefix))
          e.key.substring(reportParamPrefix.length): e.value,
    };
    return ScreenBinder<ReportPrintViewModel>(
      create: () =>
          ReportPrintViewModel(
              source: ref.read(reportSourceFactoryProvider)(
                path,
                params,
                record: record,
              ),
              accessPath: path,
              memoryKey: memoryKey,
              initialReportId: query['id'],
              printAfterLoad: query[reportActionQuery] == reportActionPrint,
              rememberedId: memoryKey == null
                  ? null
                  : ref.read(reportSelectionProvider)[memoryKey],
              onChosen: ref.read(reportSelectionProvider.notifier).select,
              gateway: ref.read(reportMasterGatewayProvider),
              canManage: ref.read(reportCanManageProvider),
              saver: ref.read(reportPdfSaverProvider),
              printer: ref.read(reportPrinterProvider),
              loadFonts: ref.read(reportFontsProvider),
              // アプリの指定は、使うたびに最新の値を読む(設定の復元・画面での選択)
              appPrinter: () => ref.read(reportAppPrinterProvider),
              language: language,
            )
            ..reload()
            ..refreshPrinters(),
      // 単体の確認(example)でも、アプリの枠の中でも動くよう、Material を持つ(透明)
      builder: (context, vm, d) => Material(
        type: MaterialType.transparency,
        child: ReportPrintView(
          appPrinter: ref.watch(reportAppPrinterProvider),
          onAppPrinterChanged: ref.read(reportAppPrinterProvider.notifier).set,
          previewBuilder: ref.watch(reportPreviewBuilderProvider),
        ),
      ),
    );
  }
}

/// 帳票の出力の View(状態・処理は [ReportPrintViewModel])。
class ReportPrintView extends ScreenView<ReportPrintViewModel> {
  const ReportPrintView({
    super.key,
    required this.appPrinter,
    required this.onAppPrinterChanged,
    required this.previewBuilder,
  });

  /// アプリが指定しているダイレクト印刷のプリンタ(空は指定なし)。
  final String appPrinter;
  final ValueChanged<String> onAppPrinterChanged;
  final ReportPreviewBuilder previewBuilder;

  @override
  Widget buildView(
    BuildContext context,
    ReportPrintViewModel vm,
    ScreenDesign d,
  ) {
    final uiLanguage = LabelScope.languageOf(context);
    // 見出し + 戻るボタン(戻れるとき)は、ほかの画面と同じ ScreenScaffold
    return ScreenScaffold(
      title: context.label('report.title'),
      body: Padding(
        padding: EdgeInsets.all(d.gapL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              // 狭い幅では、一覧を上・プレビューを下に並べる(はみ出さない)
              child: LayoutBuilder(
                builder: (context, box) {
                  final narrow = box.maxWidth < 560;
                  return Flex(
                    direction: narrow ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: narrow ? null : 280,
                        height: narrow ? 260 : null,
                        child: ListView(
                          children: [
                            ScreenPanel(
                              titleKey: 'report.list',
                              actions: [
                                ActionButton(
                                  action: vm.actReload,
                                  labelKey: 'report.reload',
                                  icon: Icons.refresh,
                                ),
                              ],
                              child: _List(
                                vm: vm,
                                d: d,
                                uiLanguage: uiLanguage,
                              ),
                            ),
                            SizedBox(height: d.gap),
                            _PrintSettings(
                              vm: vm,
                              d: d,
                              appPrinter: appPrinter,
                              onChanged: onAppPrinterChanged,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: d.gap, height: d.gap),
                      Expanded(
                        child: _Preview(
                          vm: vm,
                          d: d,
                          previewBuilder: previewBuilder,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (vm.notice != null) _Notice(vm: vm, d: d),
          ],
        ),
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
        if (vm.accessPath != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(bottom: d.gapS),
              child: Text(
                context.label('report.screen', args: {'path': vm.accessPath}),
                style: d.caption,
              ),
            ),
          ),
        for (final r in vm.reports)
          ListTile(
            key: ValueKey('report-${r.id}'),
            dense: true,
            selected: r.id == vm.selectedId,
            selectedTileColor: d.accentSoft,
            title: Text(r.name.resolve(uiLanguage.split('-').first)),
            trailing: r.isStandard
                ? Chip(
                    label: Text(
                      context.label('report.standard'),
                      style: d.caption,
                    ),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: d.accentSoft,
                  )
                : (r.isBundled
                      ? Text(context.label('report.bundled'), style: d.caption)
                      : null),
            onTap: () => vm.choose(r.id),
          ),
      ],
    );
  }
}

/// ダイレクト印刷の指定(アプリの指定)。端末のローカル設定として保存される。
class _PrintSettings extends StatelessWidget {
  const _PrintSettings({
    required this.vm,
    required this.d,
    required this.appPrinter,
    required this.onChanged,
  });

  final ReportPrintViewModel vm;
  final ScreenDesign d;
  final String appPrinter;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final names = [for (final p in vm.printers) p.name];
    // 指定の名前が、いまの一覧に無くても、選択肢に残す(消えたプリンタを黙って捨てない)
    final options = {'', ...names, if (appPrinter.isNotEmpty) appPrinter};
    final reportPrinter = vm.template?.printerName ?? '';
    final defaultName = vm.printers
        .where((p) => p.isDefault)
        .map((p) => p.name)
        .firstOrNull;
    return ScreenPanel(
      titleKey: 'print.settings',
      actions: [
        IconButton(
          tooltip: context.label('print.refresh'),
          icon: const Icon(Icons.refresh, size: 18),
          onPressed: vm.refreshPrinters,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.label('print.direct_note'), style: d.caption),
          SizedBox(height: d.gap),
          DropdownButtonFormField<String>(
            key: ValueKey('app-printer-$appPrinter-${options.length}'),
            isExpanded: true,
            initialValue: appPrinter,
            decoration: InputDecoration(
              labelText: context.label('print.app_printer'),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final o in options)
                DropdownMenuItem(
                  value: o,
                  child: Text(
                    o.isEmpty ? context.label('print.not_specified') : o,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => onChanged(v ?? ''),
          ),
          SizedBox(height: d.gap),
          Text(
            context.label(
              'print.report_printer',
              args: {
                'name': reportPrinter.isEmpty
                    ? context.label('print.not_specified')
                    : reportPrinter,
              },
            ),
            style: d.caption,
          ),
          Text(
            context.label(
              'print.default_printer',
              args: {'name': defaultName ?? context.label('print.none')},
            ),
            style: d.caption,
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.vm,
    required this.d,
    required this.previewBuilder,
  });

  final ReportPrintViewModel vm;
  final ScreenDesign d;
  final ReportPreviewBuilder previewBuilder;

  @override
  Widget build(BuildContext context) {
    final template = vm.template;
    final resolver = vm.resolver;
    if (template == null || resolver == null) {
      return ScreenPanel(
        child: Text(context.label('report.select'), style: d.caption),
      );
    }
    final pages = vm.pageCount;
    final pdf = vm.previewPdf;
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
            SizedBox(width: 150, child: _StartPageField(vm: vm)),
            if (pdf == null) ...[
              Text(context.label('report.zoom'), style: d.caption),
              SizedBox(
                width: 120,
                child: Slider(
                  key: const ValueKey('report-zoom'),
                  value: vm.zoom,
                  min: ReportPrintViewModel.zoomMin,
                  max: ReportPrintViewModel.zoomMax,
                  onChanged: vm.setZoom,
                ),
              ),
              SizedBox(width: 84, child: _ZoomField(vm: vm)),
              if (pages > 1) ...[
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: vm.page > 1 ? () => vm.setPage(vm.page - 1) : null,
                ),
                Text(
                  context.label(
                    'report.page_of',
                    args: {
                      'page': resolver.pageNumber(vm.page),
                      'pages': resolver.lastPageNumber,
                    },
                  ),
                  style: d.caption,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: vm.page < pages
                      ? () => vm.setPage(vm.page + 1)
                      : null,
                ),
              ],
            ],
          ],
        ),
        SizedBox(height: d.gapS),
        Wrap(
          spacing: d.gap,
          runSpacing: d.gapS,
          children: [
            if (pdf == null)
              ActionButton(
                action: vm.actPreview,
                labelKey: 'print.preview',
                icon: Icons.preview_outlined,
              )
            else
              OutlinedButton.icon(
                key: const ValueKey('close-preview'),
                onPressed: vm.closePdfPreview,
                icon: const Icon(Icons.close, size: 18),
                label: Text(context.label('print.preview_close')),
              ),
            ActionButton(
              action: vm.actPrint,
              labelKey: 'print.print',
              icon: Icons.print_outlined,
            ),
            ActionButton(
              action: vm.actDirectPrint,
              labelKey: 'print.direct',
              icon: Icons.bolt_outlined,
              filled: true,
              tooltipKey: 'print.direct_tooltip',
            ),
            ActionButton(
              action: vm.actExport,
              labelKey: 'report.export',
              icon: Icons.picture_as_pdf_outlined,
            ),
            if (vm.hasKeys)
              ActionButton(
                action: vm.actExportKeys,
                labelKey: 'report.export_keys',
                icon: Icons.key_outlined,
                tooltipKey: 'report.export_keys_tooltip',
              ),
            if (vm.canManage)
              ActionButton(
                action: vm.actSetStandard,
                labelKey: 'report.set_standard',
                icon: Icons.star_outline,
                tooltipKey: 'report.set_standard_tooltip',
              ),
          ],
        ),
        SizedBox(height: d.gap),
        Expanded(
          child: pdf != null
              ? previewBuilder(context, pdf, vm.selectedId ?? 'report')
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: d.surfaceAlt,
                    borderRadius: d.borderRadius,
                  ),
                  // 画面(表示の幅)に追随する: 1 = 用紙の幅が表示の幅に収まる大きさ
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final inner = box.maxWidth - d.gapL * 2;
                      final fit = inner > 0
                          ? inner / template.page.widthMm
                          : 1.0;
                      return SingleChildScrollView(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Padding(
                            padding: EdgeInsets.all(d.gapL),
                            child: ReportPageView(
                              template: template,
                              resolver: resolver,
                              zoom: fit * vm.zoom,
                              page: vm.page,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// 開始のページ番号(ページ番号の指定はこれだけ)。確定(Enter・フォーカスが外れたとき)で反映する。
/// 拡大(%)の入力。スライダーと同じ値を持つ。確定(Enter・フォーカスを外す)で反映し、範囲に収める。
class _ZoomField extends StatefulWidget {
  const _ZoomField({required this.vm});

  final ReportPrintViewModel vm;

  @override
  State<_ZoomField> createState() => _ZoomFieldState();
}

class _ZoomFieldState extends State<_ZoomField> {
  late final _controller = TextEditingController(text: _percent);
  late final _focus = FocusNode()..addListener(_onFocus);

  String get _percent => '${(widget.vm.zoom * 100).round()}';

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_sync);
  }

  /// スライダーなどで値が変わったら、入力中でなければ表示を合わせる。
  void _sync() {
    if (!_focus.hasFocus && _controller.text != _percent)
      _controller.text = _percent;
  }

  void _onFocus() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    final n = int.tryParse(_controller.text.trim());
    if (n != null) widget.vm.setZoom(n / 100);
    _controller.text = _percent;
  }

  @override
  void dispose() {
    widget.vm.removeListener(_sync);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('report-zoom-percent'),
    controller: _controller,
    focusNode: _focus,
    keyboardType: TextInputType.number,
    textAlign: TextAlign.end,
    decoration: const InputDecoration(
      suffixText: '%',
      isDense: true,
      border: OutlineInputBorder(),
    ),
    onSubmitted: (_) => _commit(),
  );
}

class _StartPageField extends StatefulWidget {
  const _StartPageField({required this.vm});

  final ReportPrintViewModel vm;

  @override
  State<_StartPageField> createState() => _StartPageFieldState();
}

class _StartPageFieldState extends State<_StartPageField> {
  late final _controller = TextEditingController(
    text: '${widget.vm.startPage}',
  );
  late final _focus = FocusNode()..addListener(_onFocus);

  void _onFocus() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    final n = int.tryParse(_controller.text.trim());
    if (n != null && n != widget.vm.startPage) widget.vm.setStartPage(n);
    _controller.text = '${widget.vm.startPage}';
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('start-page'),
    controller: _controller,
    focusNode: _focus,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: context.label('report.start_page'),
      isDense: true,
      border: const OutlineInputBorder(),
    ),
    onSubmitted: (_) => _commit(),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.vm, required this.d});

  final ReportPrintViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final n = vm.notice!;
    const ok = {
      ReportNotice.exported,
      ReportNotice.printed,
      ReportNotice.directPrinted,
      ReportNotice.standardChanged,
      ReportNotice.keysExported,
    };
    final failed = !ok.contains(n);
    final source =
        n == ReportNotice.directPrinted && vm.lastPrinterSource != null
        ? context.label('print.source.${vm.lastPrinterSource!.name}')
        : '';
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
              [
                context.label('notice.${n.name}'),
                vm.noticeDetail,
                if (source.isNotEmpty) '($source)',
              ].where((s) => s.isNotEmpty).join('  '),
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
