import 'package:app_shell/app_shell.dart' show ScreenScaffold;
import 'package:loadux_lib/loadux_lib.dart';
import 'package:factory_sim/factory_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:screen_mvvm/screen_mvvm.dart';

import 'simulation_gateway.dart';
import 'simulation_view_model.dart';

/// 生産シミュレーションの画面。取得元を Provider から受け取って ViewModel を作り、画面(View)に結び付ける。
class SimulationScreen extends ConsumerWidget {
  const SimulationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ScreenBinder<SimulationViewModel>(
        create: () =>
            SimulationViewModel(
                gateway: ref.read(simulationGatewayProvider),
                canManage: ref.read(simulationCanManageProvider),
              )
              ..reload.execute()
              ..refreshHistory.execute()
              ..refreshQuotations.execute()
              ..loadSettings.execute(),
        builder: (context, vm, d) => const SimulationView(),
      );
}

class SimulationView extends ScreenView<SimulationViewModel> {
  const SimulationView({super.key});

  @override
  Widget buildView(
    BuildContext context,
    SimulationViewModel vm,
    ScreenDesign d,
  ) {
    // 見出し(戻るボタン・パンくず)と画面の地は、ほかの画面と同じ ScreenScaffold(テーマの色)
    return ScreenScaffold(
      title: context.label('sim.title'),
      body: DefaultTabController(
        length: 5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabBar(
              tabs: [
                Tab(text: context.label('sim.tab.due')),
                Tab(text: context.label('sim.tab.mrp')),
                Tab(text: context.label('sim.tab.history')),
                Tab(text: context.label('sim.tab.quotation')),
                Tab(text: context.label('sim.tab.settings')),
              ],
            ),
            if (vm.isBusy) const LoadingBar(),
            _ErrorLine(vm: vm),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: EdgeInsets.all(d.gap),
                    children: [
                      _Toolbar(vm: vm, d: d),
                      SizedBox(height: d.gap),
                      _SettingsPanel(vm: vm, d: d),
                      SizedBox(height: d.gap),
                      _CandidatesPanel(vm: vm, d: d, showCustomer: false),
                      SizedBox(height: d.gap),
                      _Results(vm: vm, d: d),
                      SizedBox(height: d.gap),
                      _Assumptions(vm: vm, d: d),
                    ],
                  ),
                  ListView(
                    padding: EdgeInsets.all(d.gap),
                    children: [
                      Text(context.label('sim.mrp.note'), style: d.body),
                      SizedBox(height: d.gap),
                      _CandidatesPanel(vm: vm, d: d, showCustomer: true),
                      SizedBox(height: d.gap),
                      _MrpPanel(vm: vm, d: d),
                    ],
                  ),
                  ListView(
                    padding: EdgeInsets.all(d.gap),
                    children: [_HistoryPanel(vm: vm, d: d)],
                  ),
                  ListView(
                    padding: EdgeInsets.all(d.gap),
                    children: [
                      Text(context.label('sim.q.note'), style: d.body),
                      SizedBox(height: d.gap),
                      _CandidatesPanel(
                        vm: vm,
                        d: d,
                        showCustomer: true,
                        showPrice: true,
                      ),
                      SizedBox(height: d.gap),
                      _QuotationPanel(vm: vm, d: d),
                    ],
                  ),
                  ListView(
                    padding: EdgeInsets.all(d.gap),
                    children: [_SettingsEditor(vm: vm, d: d)],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.vm});
  final SimulationViewModel vm;

  @override
  Widget build(BuildContext context) {
    final e =
        vm.error ??
        vm.reload.lastError ??
        vm.run.lastError ??
        vm.mrpPreview.lastError;
    if (e == null) return const SizedBox.shrink();
    final d = ScreenDesign.of(context);
    final text = e is SimulationInputException
        ? context.label('sim.error.${e.kind.name}')
        : e.toString().contains('承認が済んでいない見積')
        ? context.label('sim.error.notApproved')
        : '${context.label('sim.error.other')}: $e';
    return Padding(
      padding: EdgeInsets.all(d.gap),
      child: Text(text, style: d.body.copyWith(color: d.danger)),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: d.gap,
    runSpacing: d.gap,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(
        width: 140,
        child: TextFormField(
          initialValue: '${vm.horizonDays}',
          decoration: InputDecoration(
            labelText: context.label('sim.horizon'),
            isDense: true,
          ),
          keyboardType: TextInputType.number,
          onChanged: (v) => vm.horizonDays = int.tryParse(v) ?? vm.horizonDays,
        ),
      ),
      ActionButton(
        action: vm.reload,
        labelKey: 'sim.reload',
        icon: Icons.refresh,
      ),
      ActionButton(
        action: vm.run,
        labelKey: 'sim.run',
        icon: Icons.play_arrow,
        filled: true,
      ),
      SizedBox(
        width: 220,
        child: TextField(
          decoration: InputDecoration(
            labelText: context.label('sim.remarks'),
            isDense: true,
          ),
          onChanged: (v) => vm.remarks = v,
        ),
      ),
      ActionButton(
        action: vm.save,
        labelKey: 'sim.save',
        icon: Icons.save_outlined,
      ),
    ],
  );
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  Widget _num(BuildContext context, String key, void Function(double?) set) =>
      SizedBox(
        width: 160,
        child: TextField(
          decoration: InputDecoration(
            labelText: context.label(key),
            isDense: true,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => set(double.tryParse(v)),
        ),
      );

  @override
  Widget build(BuildContext context) => ScreenPanel(
    titleKey: 'sim.settings',
    child: Wrap(
      spacing: d.gap,
      runSpacing: d.gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _num(context, 'sim.transfer', (v) => vm.transferHours = v),
        _num(context, 'sim.setup', (v) => vm.setupHours = v),
        _num(context, 'sim.overtime', (v) => vm.overtimeHoursPerDay = v),
        _num(
          context,
          'sim.workers',
          (v) => vm.workers = (v == null || v < 1) ? null : v.floor(),
        ),
        DropdownButton<SupplierDelayMode>(
          value: vm.supplierDelay,
          items: [
            for (final m in SupplierDelayMode.values)
              DropdownMenuItem(
                value: m,
                child: Text(context.label('sim.supplier_delay.${m.name}')),
              ),
          ],
          onChanged: (m) {
            vm.supplierDelay = m ?? SupplierDelayMode.none;
            vm.touched();
          },
          hint: Text(context.label('sim.supplier_delay')),
        ),
        FilterChip(
          label: Text(context.label('sim.defect')),
          selected: vm.useDefectRate,
          onSelected: (v) {
            vm.useDefectRate = v;
            vm.touched();
          },
        ),
      ],
    ),
  );
}

class _CandidatesPanel extends StatelessWidget {
  const _CandidatesPanel({
    required this.vm,
    required this.d,
    required this.showCustomer,
    this.showPrice = false,
  });
  final SimulationViewModel vm;
  final ScreenDesign d;
  final bool showCustomer;
  final bool showPrice;

  @override
  Widget build(BuildContext context) => ScreenPanel(
    titleKey: 'sim.candidates',
    actions: [
      TextButton.icon(
        onPressed: vm.items.isEmpty ? null : vm.addCandidate,
        icon: const Icon(Icons.add),
        label: Text(context.label('sim.candidate_add')),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < vm.candidates.length; i++)
          Padding(
            key: ObjectKey(vm.candidates[i]),
            padding: EdgeInsets.only(bottom: d.gap),
            child: _CandidateRow(
              vm: vm,
              index: i,
              d: d,
              showCustomer: showCustomer,
              showPrice: showPrice,
            ),
          ),
      ],
    ),
  );
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    required this.vm,
    required this.index,
    required this.d,
    required this.showCustomer,
    this.showPrice = false,
  });
  final SimulationViewModel vm;
  final int index;
  final ScreenDesign d;
  final bool showCustomer;
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    final c = vm.candidates[index];
    return Wrap(
      spacing: d.gap,
      runSpacing: d.gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<String>(
          value: vm.items.any((i) => i.id == c.itemId) ? c.itemId : null,
          hint: Text(context.label('sim.item')),
          items: [
            for (final i in vm.items)
              DropdownMenuItem(value: i.id, child: Text(i.code)),
          ],
          onChanged: (v) {
            if (v != null) c.itemId = v;
            vm.touched();
          },
        ),
        SizedBox(
          width: 100,
          child: TextFormField(
            initialValue: _num(c.quantity),
            decoration: InputDecoration(
              labelText: context.label('sim.quantity'),
              isDense: true,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => c.quantity = double.tryParse(v) ?? 0,
          ),
        ),
        SizedBox(
          width: 190,
          child: TextFormField(
            initialValue:
                c.desiredDue?.toIso8601String().substring(0, 10) ?? '',
            decoration: InputDecoration(
              labelText: context.label('sim.due'),
              isDense: true,
            ),
            onChanged: (v) => c.desiredDue = DateTime.tryParse(v),
          ),
        ),
        if (showPrice)
          SizedBox(
            width: 110,
            child: TextFormField(
              initialValue: c.unitPrice == null ? '' : _num(c.unitPrice!),
              decoration: InputDecoration(
                labelText: context.label('sim.q.unit_price'),
                isDense: true,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (v) => c.unitPrice = double.tryParse(v),
            ),
          ),
        FilterChip(
          label: Text(context.label('sim.express')),
          selected: c.express,
          onSelected: (v) {
            c.express = v;
            vm.touched();
          },
        ),
        if (showCustomer)
          DropdownButton<String>(
            value: vm.customers.any((x) => x.id == c.customerId)
                ? c.customerId
                : null,
            hint: Text(context.label('sim.customer')),
            items: [
              for (final x in vm.customers)
                DropdownMenuItem(value: x.id, child: Text(x.label)),
            ],
            onChanged: (v) {
              c.customerId = v;
              vm.touched();
            },
          ),
        IconButton(
          tooltip: context.label('sim.candidate_remove'),
          onPressed: () => vm.removeCandidate(index),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    );
  }
}

/// 整数なら小数を出さない(3.0 → 3)。
String _num(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

String _date(DateTime? t) => t == null
    ? ''
    : '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _Results extends StatelessWidget {
  const _Results({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final r = vm.result;
    if (r == null) {
      return Text(
        context.label(vm.loaded ? 'sim.no_result' : 'sim.not_loaded'),
        style: d.body,
      );
    }
    final hasCandidate = r.candidates.isNotEmpty;
    return ScreenPanel(
      titleKey: 'sim.results',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                DataColumn(label: Text(context.label('sim.col.order'))),
                DataColumn(label: Text(context.label('sim.col.due'))),
                DataColumn(label: Text(context.label('sim.col.completion'))),
                DataColumn(
                  label: Text(context.label('sim.col.slack')),
                  numeric: true,
                ),
                if (hasCandidate)
                  DataColumn(
                    label: Text(context.label('sim.col.change')),
                    numeric: true,
                  ),
                DataColumn(label: Text(context.label('sim.col.state'))),
              ],
              rows: [
                for (final j in r.jobs.where((j) => !j.isForecast))
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          j.isCandidate
                              ? '${j.label} (${context.label('sim.candidate_mark')}${j.express ? ' / ${context.label('sim.express')}' : ''})'
                              : j.label,
                        ),
                      ),
                      DataCell(Text(_date(j.dueAt))),
                      DataCell(Text(_date(j.completionAt))),
                      DataCell(Text(j.slackDays?.toStringAsFixed(1) ?? '')),
                      if (hasCandidate)
                        DataCell(
                          Text(() {
                            final before = vm.baselineSlackDays(j.id);
                            final after = j.slackDays;
                            if (before == null || after == null) return '';
                            return (after - before).toStringAsFixed(1);
                          }()),
                        ),
                      DataCell(
                        Text(
                          j.unfinished
                              ? context.label('sim.unfinished')
                              : context.label(j.isLate ? 'sim.late' : 'sim.ok'),
                          style: d.body.copyWith(
                            color: j.isLate ? d.danger : d.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          SizedBox(height: d.gapL),
          _LoadChart(vm: vm, d: d),
        ],
      ),
    );
  }
}

class _LoadChart extends StatelessWidget {
  const _LoadChart({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  String _cat(DateTime t) => switch (vm.granularity) {
    Granularity.hour => '${t.month}/${t.day} ${t.hour}時',
    Granularity.day || Granularity.week => '${t.month}/${t.day}',
    Granularity.month => '${t.year}/${t.month}',
    Granularity.year => '${t.year}',
  };

  @override
  Widget build(BuildContext context) {
    final series = vm.loadSeries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: d.gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(context.label('sim.load'), style: d.title),
            SegmentedButton<Granularity>(
              segments: [
                for (final g in Granularity.values)
                  ButtonSegment(
                    value: g,
                    label: Text(context.label('sim.granularity.${g.name}')),
                  ),
              ],
              selected: {vm.granularity},
              onSelectionChanged: (s) {
                vm.granularity = s.first;
                vm.touched();
              },
            ),
            DropdownButton<String?>(
              value: vm.equipmentId,
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(context.label('sim.load.all')),
                ),
                for (final e in vm.equipments)
                  DropdownMenuItem(value: e.id, child: Text(e.code)),
              ],
              onChanged: (v) {
                vm.equipmentId = v;
                vm.touched();
              },
            ),
          ],
        ),
        SizedBox(height: d.gap),
        if (series.isNotEmpty)
          BarLineGraph(
            title: context.label('sim.load'),
            data: BarLineData(
              categories: [for (final b in series) _cat(b.start)],
              stacks: [
                GraphSeries(
                  label: context.label('sim.load.busy'),
                  values: [for (final b in series) b.busyHours],
                ),
              ],
              line: GraphSeries(
                label: context.label('sim.load.capacity'),
                values: [for (final b in series) b.capacityHours],
              ),
              sharedAxis: true,
            ),
            unavailableText: context.label('sim.no_result'),
          ),
      ],
    );
  }
}

class _Assumptions extends StatelessWidget {
  const _Assumptions({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final list = vm.result?.assumptions ?? const <Assumption>[];
    if (list.isEmpty) return const SizedBox.shrink();
    return ScreenPanel(
      titleKey: 'sim.assumptions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final a in list)
            Padding(
              padding: EdgeInsets.only(bottom: d.gapS),
              child: Text(
                a.missingInput
                    ? '[${context.label('sim.missing_input')}] ${a.text}'
                    : a.text,
                style: d.body.copyWith(
                  color: a.missingInput ? d.danger : d.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MrpPanel extends StatelessWidget {
  const _MrpPanel({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) {
    final s = vm.mrpSummary;
    return ScreenPanel(
      titleKey: 'sim.tab.mrp',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ActionButton(
            action: vm.mrpPreview,
            labelKey: 'sim.mrp.run',
            icon: Icons.fact_check_outlined,
            filled: true,
          ),
          if (s != null) ...[
            SizedBox(height: d.gap),
            Text(
              context.label('sim.mrp.suggestions', args: {'n': s.suggestions}),
              style: d.body,
            ),
            Text(
              context.label('sim.mrp.peggings', args: {'n': s.peggings}),
              style: d.body,
            ),
            Text(
              context.label('sim.mrp.loads', args: {'n': s.loads}),
              style: d.body,
            ),
            if (s.rolledBack)
              Text(context.label('sim.mrp.rolled_back'), style: d.caption),
          ],
        ],
      ),
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) => ScreenPanel(
    titleKey: 'sim.tab.history',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.label('sim.history.note'), style: d.caption),
        SizedBox(height: d.gap),
        ActionButton(
          action: vm.refreshHistory,
          labelKey: 'sim.history.refresh',
          icon: Icons.refresh,
        ),
        SizedBox(height: d.gap),
        if (vm.history.isEmpty)
          Text(context.label('sim.history.empty'), style: d.body),
        for (final h in vm.history)
          ListTile(
            dense: true,
            title: Text('${h.symbol}  ${_date(h.runAt)}'),
            subtitle: Text(
              [
                context.label(
                  'sim.history.summary',
                  args: {
                    'jobs': h.summary['jobs'] ?? '-',
                    'late': h.summary['late'] ?? '-',
                    'candidates': h.summary['candidates'] ?? '-',
                  },
                ),
                if (h.remarks != null && h.remarks!.isNotEmpty) h.remarks!,
              ].join(' / '),
            ),
          ),
      ],
    ),
  );
}

class _QuotationPanel extends StatelessWidget {
  const _QuotationPanel({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  @override
  Widget build(BuildContext context) => ScreenPanel(
    titleKey: 'sim.tab.quotation',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: d.gap,
          runSpacing: d.gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 210,
              child: TextField(
                decoration: InputDecoration(
                  labelText: context.label('sim.q.valid_until'),
                  isDense: true,
                ),
                onChanged: (v) => vm.validUntil = DateTime.tryParse(v),
              ),
            ),
            FilterChip(
              label: Text(context.label('sim.q.submit')),
              selected: vm.submitQuotation,
              onSelected: (v) {
                vm.submitQuotation = v;
                vm.touched();
              },
            ),
            ActionButton(
              action: vm.run,
              labelKey: 'sim.run',
              icon: Icons.play_arrow,
            ),
            ActionButton(
              action: vm.registerQuotation,
              labelKey: 'sim.q.register',
              icon: Icons.request_quote_outlined,
              filled: true,
            ),
            ActionButton(
              action: vm.refreshQuotations,
              labelKey: 'sim.q.refresh',
              icon: Icons.refresh,
            ),
          ],
        ),
        // 状態の行は、高さを固定する(出たり消えたりして、下の行のボタンが動かないように)
        SizedBox(
          height: 44,
          child: Align(
            alignment: Alignment.centerLeft,
            child: vm.reviseOf != null
                ? Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.label(
                            'sim.q.revising',
                            args: {'n': vm.reviseOf!.symbol},
                          ),
                          style: d.body,
                        ),
                      ),
                      TextButton(
                        onPressed: vm.cancelRevise,
                        child: Text(context.label('sim.q.revise_cancel')),
                      ),
                    ],
                  )
                : vm.lastOrderNumber != null
                ? Text(
                    context.label(
                      'sim.q.order_done',
                      args: {'n': vm.lastOrderNumber},
                    ),
                    style: d.body,
                  )
                : vm.result == null
                ? Text(
                    context.label('sim.error.noResult'),
                    style: d.body.copyWith(color: d.muted),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        if (vm.quotations.isEmpty)
          Text(context.label('sim.q.empty'), style: d.body),
        for (final q in vm.quotations) ...[
          ListTile(
            dense: true,
            title: Text('${q.symbol}  ${_date(q.quotedAt)}'),
            subtitle: Text(
              [
                if (q.stakeholderId.isNotEmpty)
                  vm.customerLabel(q.stakeholderId),
                if (q.validUntil != null) _date(q.validUntil).substring(0, 10),
                if (q.approvalRequired && !q.ordered)
                  context.label('sim.q.approval'),
                if (q.remarks != null && q.remarks!.isNotEmpty) q.remarks!,
              ].join(' / '),
            ),
            trailing: Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () => vm.quotationDetails.containsKey(q.id)
                      ? vm.hideQuotationDetails(q.id)
                      : vm.showQuotationDetails(q.id),
                  child: Text(
                    context.label(
                      vm.quotationDetails.containsKey(q.id)
                          ? 'sim.q.hide'
                          : 'sim.q.details',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => vm.reviseQuotation(q),
                  child: Text(context.label('sim.q.revise')),
                ),
                if (q.ordered)
                  Text(context.label('sim.q.ordered'))
                else ...[
                  TextButton(
                    onPressed: () => vm.setLost(q.id, !q.lost),
                    child: Text(
                      context.label(
                        q.lost ? 'sim.q.unmark_lost' : 'sim.q.mark_lost',
                      ),
                    ),
                  ),
                  if (q.lost)
                    Text(context.label('sim.q.lost'))
                  else
                    TextButton(
                      onPressed: () => vm.orderFromQuotation(q.id),
                      child: Text(context.label('sim.q.to_order')),
                    ),
                ],
              ],
            ),
          ),
          if (vm.quotationDetails[q.id] case final ds?)
            Padding(
              padding: const EdgeInsets.only(left: 32, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final x in ds)
                    Text(
                      [
                        vm.itemCode(x.itemId),
                        '×${_num(x.quantity)}',
                        if (x.unitPrice != null) '@${_num(x.unitPrice!)}',
                        if (x.express) context.label('sim.express'),
                        if (x.desiredDue != null)
                          _date(x.desiredDue).substring(0, 10),
                        if (x.answerDue != null)
                          '→ ${_date(x.answerDue).substring(0, 10)}',
                      ].join('  '),
                      style: d.body,
                    ),
                ],
              ),
            ),
        ],
      ],
    ),
  );
}

class _SettingsEditor extends StatelessWidget {
  const _SettingsEditor({required this.vm, required this.d});
  final SimulationViewModel vm;
  final ScreenDesign d;

  Widget _num(BuildContext context, String labelKey, String key) => SizedBox(
    width: 190,
    child: TextFormField(
      key: ValueKey('${key}_${vm.settingsDraft.hashCode}'),
      initialValue: vm.settingNum(key)?.toString() ?? '',
      enabled: vm.canManage,
      decoration: InputDecoration(
        labelText: context.label(labelKey),
        isDense: true,
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) => vm.setSettingNum(key, v),
    ),
  );

  Widget _flag(
    BuildContext context,
    String labelKey,
    String key, {
    bool defaultValue = false,
  }) => FilterChip(
    label: Text(context.label(labelKey)),
    selected: vm.settingFlag(key, defaultValue: defaultValue),
    onSelected: vm.canManage ? (v) => vm.setSettingFlag(key, v) : null,
  );

  @override
  Widget build(BuildContext context) {
    final templateItem = vm.templateValue('item_id');
    return ScreenPanel(
      titleKey: 'sim.tab.settings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.label('sim.s.note'), style: d.caption),
          if (!vm.canManage)
            Text(
              context.label('sim.s.read_only'),
              style: d.body.copyWith(color: d.danger),
            ),
          SizedBox(height: d.gap),
          Wrap(
            spacing: d.gap,
            runSpacing: d.gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _num(context, 'sim.transfer', 'transferHours'),
              _num(context, 'sim.setup', 'setupHours'),
              _num(context, 'sim.overtime', 'overtimeHoursPerDay'),
              _num(context, 'sim.workers', 'workers'),
              _num(context, 'sim.s.repair', 'repairHours'),
              DropdownButton<String>(
                value:
                    const [
                      'none',
                      'expected',
                      'mean',
                    ].contains(vm.settingText('supplierDelay'))
                    ? vm.settingText('supplierDelay')
                    : 'none',
                items: [
                  for (final m in const ['none', 'expected', 'mean'])
                    DropdownMenuItem(
                      value: m,
                      child: Text(context.label('sim.supplier_delay.$m')),
                    ),
                ],
                onChanged: vm.canManage
                    ? (v) => vm.setSettingText('supplierDelay', v)
                    : null,
              ),
              _flag(context, 'sim.s.failure', 'equipmentFailure'),
              _flag(context, 'sim.defect', 'useDefectRate'),
              _flag(
                context,
                'sim.s.calibration',
                'useCalibration',
                defaultValue: true,
              ),
              _flag(context, 'sim.s.future', 'useFutureOrders'),
            ],
          ),
          SizedBox(height: d.gap),
          Wrap(
            spacing: d.gap,
            runSpacing: d.gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<String?>(
                value: vm.items.any((i) => i.id == templateItem)
                    ? templateItem as String
                    : null,
                hint: Text(context.label('sim.s.future_item')),
                items: [
                  for (final i in vm.items)
                    DropdownMenuItem(value: i.id, child: Text(i.code)),
                ],
                onChanged: vm.canManage
                    ? (v) {
                        vm.setTemplateValue('item_id', v);
                        vm.touched();
                      }
                    : null,
              ),
              SizedBox(
                width: 190,
                child: TextFormField(
                  key: ValueKey('tq_${vm.settingsDraft.hashCode}'),
                  initialValue: vm.templateValue('quantity')?.toString() ?? '',
                  enabled: vm.canManage,
                  decoration: InputDecoration(
                    labelText: context.label('sim.s.future_qty'),
                    isDense: true,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => vm.setTemplateValue('quantity', v),
                ),
              ),
              SizedBox(
                width: 190,
                child: TextFormField(
                  key: ValueKey('to_${vm.settingsDraft.hashCode}'),
                  initialValue:
                      vm.templateValue('due_offset_days')?.toString() ?? '',
                  enabled: vm.canManage,
                  decoration: InputDecoration(
                    labelText: context.label('sim.s.future_offset'),
                    isDense: true,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => vm.setTemplateValue('due_offset_days', v),
                ),
              ),
            ],
          ),
          SizedBox(height: d.gap),
          Wrap(
            spacing: d.gap,
            children: [
              ActionButton(
                action: vm.loadSettings,
                labelKey: 'sim.s.load',
                icon: Icons.refresh,
              ),
              ActionButton(
                action: vm.saveSettings,
                labelKey: 'sim.s.save',
                icon: Icons.save_outlined,
                filled: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
