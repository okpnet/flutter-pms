import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:go_router/go_router.dart';
import 'package:localized_values/localized_values.dart';
import 'package:report/report.dart';
import 'package:report/report_api.dart';
import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';
import 'package:settings_keeper/settings_keeper.dart';

class _Saver implements IReportPdfSaver {
  @override
  Future<String?> save({required String fileName, required Uint8List bytes}) async => 'x.pdf';
}

class _Printer implements IReportPrinter {
  @override
  Future<List<PrinterInfo>> listPrinters() async => const [];
  @override
  Future<bool> printWithDialog(Uint8List pdf, {String name = 'Document'}) async => true;
  @override
  Future<bool> directPrint(Uint8List pdf, PrinterInfo printer, {String name = 'Document'}) async => true;
}

/// 画面(`/e/order`)のデータの提供元。呼ばれた条件を記録する。
class _OrderData implements IReportDataProvider {
  ReportDataRequest? last;

  @override
  Future<ReportInput> input(ReportDataRequest request) async {
    last = request;
    return ReportInput(
      common: {
        'customer': {'name': '受注の画面の顧客'},
        'issuedAt': '2026-12-01',
        'total': 100,
      },
      rows: [for (var i = 0; i < 3; i++) {'name': '受注 $i', 'quantity': 1, 'price': 10, 'amount': 10}],
    );
  }
}

ReportTemplate _template(String title) => sampleInvoiceTemplate().copyWith(
  name: title,
  labels: LabelCatalog.fromJson({
    'labels': {
      'invoice.title': {'ja': title, 'en': title},
      'invoice.customer': {'ja': '請求先', 'en': 'Bill to'},
      'invoice.issued': {'ja': '発行日', 'en': 'Issued'},
      'invoice.item': {'ja': '品名', 'en': 'Item'},
      'invoice.quantity': {'ja': '数量', 'en': 'Qty'},
      'invoice.price': {'ja': '単価', 'en': 'Price'},
      'invoice.amount': {'ja': '金額', 'en': 'Amount'},
      'invoice.total': {'ja': '合計', 'en': 'Total'},
    },
  }),
);

String _json(ReportTemplate t) => jsonEncode(t.toJson());

ReportMasterEntry _entry(String id, String code, String name, {bool isDefault = false, String path = '/e/order'}) =>
    ReportMasterEntry(
      id: id,
      code: code,
      name: LocalizedValues({'ja': name}),
      isDefault: isDefault,
      accessPath: path,
      revision: 2,
      fileId: 'f-$id',
      fileName: '$code.json',
      fileMediaType: 'application/json',
    );

BundledReportDefinition _bundled() => BundledReportDefinition(
  id: 'order',
  name: LocalizedValues({'ja': '受注(同梱の標準)'}),
  template: _template('同梱の標準'),
);

Future<ReportFonts> _fonts() async {
  Uint8List read(String n) => File('../../foundation/markdown_pdf/assets/fonts/$n').readAsBytesSync();
  return ReportFonts(regular: read('BIZUDPMincho-Regular.ttf'), bold: read('BIZUDPMincho-Bold.ttf'));
}

void main() {
  late InMemoryReportMasterGateway gateway;

  setUp(() {
    gateway = InMemoryReportMasterGateway(
      entries: [
        _entry('1', 'B-LONG', '受注一覧(詳細)'),
        _entry('2', 'A-STD', '受注一覧(標準)', isDefault: true),
        _entry('3', 'Z-ETC', '受注一覧(その他)'),
        _entry('9', 'OTHER', '別の画面', path: '/e/purchase'),
      ],
      templates: {
        '1': _json(_template('詳細版')),
        '2': _json(_template('標準版')),
        '3': 'これは JSON ではない',
      },
    );
  });

  group('MasterReportSource(DB の標準 > 同梱の標準)', () {
    test('画面のレポートだけを、標準を先頭に、コード順で一覧する。他の画面のものは出さない', () async {
      final s = MasterReportSource(accessPath: '/e/order', gateway: gateway);
      final list = await s.list();
      expect(list.map((r) => r.id), ['db:2', 'db:1', 'db:3']);
      expect(list.first.isStandard, isTrue);
      expect(list.skip(1).any((r) => r.isStandard), isFalse);
      expect(list.first.revision, 2);
    });

    test('DB に標準があれば、同梱は標準にならない(一覧の最後に出る)。無ければ、同梱が標準になる', () async {
      final withDb = await MasterReportSource(accessPath: '/e/order', gateway: gateway, bundled: _bundled()).list();
      expect(withDb.last.id, 'bundled:order');
      expect(withDb.last.isBundled, isTrue);
      expect(withDb.last.isStandard, isFalse);
      expect(withDb.where((r) => r.isStandard).map((r) => r.id), ['db:2']);

      final noStd = InMemoryReportMasterGateway(entries: [_entry('1', 'X', 'X')], templates: {'1': _json(_template('X'))});
      final fallback = await MasterReportSource(accessPath: '/e/order', gateway: noStd, bundled: _bundled()).list();
      expect(fallback.where((r) => r.isStandard).map((r) => r.id), ['bundled:order']);

      final none = await MasterReportSource(
        accessPath: '/e/none',
        gateway: gateway,
        bundled: _bundled(),
      ).list();
      expect(none.map((r) => r.id), ['bundled:order']);
      expect(none.single.isStandard, isTrue, reason: 'DB が空の画面は、同梱の標準');
    });

    test('読み込み: DB のレポートの定義(JSON)・同梱・データの提供元の結果。読めないものは StateError', () async {
      final data = _OrderData();
      final s = MasterReportSource(
        accessPath: '/e/order',
        gateway: gateway,
        bundled: _bundled(),
        params: {'status': 'open'},
        inputBuilder: (t, p) => data.input(ReportDataRequest(accessPath: '/e/order', template: t, params: p)),
      );
      final b = await s.load('db:2');
      expect(b.template.name, '標準版');
      expect(b.input.rows, hasLength(3), reason: '画面の提供元のデータ');
      expect(data.last!.params, {'status': 'open'});
      expect(data.last!.accessPath, '/e/order');
      expect((await s.load('bundled:order')).template.name, '同梱の標準');
      await expectLater(s.load('db:3'), throwsA(isA<StateError>()), reason: 'JSON でない');
      await expectLater(s.load('db:999'), throwsA(isA<StateError>()));
      await expectLater(s.load('bundled:other'), throwsA(isA<StateError>()));
      await expectLater(s.load('zzz'), throwsA(isA<StateError>()));
      // 提供元が無いときは、帳票の確認用のデータ
      final noProvider = MasterReportSource(accessPath: '/e/order', gateway: gateway);
      expect((await noProvider.load('db:1')).input.common, _template('詳細版').sampleData);
    });

    test('標準の切り替え(窓口): 同じ画面の標準が 1 件のまま入れ替わる。他の画面には影響しない', () async {
      await gateway.setDefault('1');
      final list = await gateway.listForScreen('/e/order');
      expect(list.where((e) => e.isDefault).map((e) => e.id), ['1']);
      expect((await gateway.listForScreen('/e/purchase')).single.isDefault, isFalse);
      await expectLater(gateway.setDefault('nothing'), throwsA(isA<StateError>()));
    });
  });

  group('ViewModel(画面のレポート)', () {
    ReportPrintViewModel vm0({
      String? initial,
      String? remembered,
      bool canManage = false,
      void Function(String, String)? onChosen,
    }) {
      final vm = ReportPrintViewModel(
        source: MasterReportSource(
          accessPath: '/e/order',
          gateway: gateway,
          bundled: _bundled(),
          inputBuilder: (t, p) => _OrderData().input(ReportDataRequest(accessPath: '/e/order', template: t, params: p)),
        ),
        saver: _Saver(),
        printer: _Printer(),
        loadFonts: _fonts,
        accessPath: '/e/order',
        initialReportId: initial,
        rememberedId: remembered,
        onChosen: onChosen,
        gateway: gateway,
        canManage: canManage,
      );
      addTearDown(vm.dispose);
      return vm;
    }

    test('最初に開くレポート: 画面の指定 > 利用者が最後に選んだもの > 画面の標準', () async {
      var vm = vm0();
      await vm.reload();
      expect(vm.selectedId, 'db:2', reason: '画面の標準');
      vm = vm0(remembered: 'db:1');
      await vm.reload();
      expect(vm.selectedId, 'db:1');
      vm = vm0(initial: 'db:3', remembered: 'db:1');
      await vm.reload();
      // 画面の指定が読めない(JSON でない)ときも、画面は開く(その画面の標準に切り替え、失敗を通知する)
      vm = vm0(initial: 'db:3');
      await vm.reload();
      expect(vm.selectedId, 'db:2');
      expect(vm.notice, ReportNotice.loadFailed);
    });

    test('指定したレポートが一覧に無いときは、次の候補(利用者の選択 → 標準)にする', () async {
      var vm = vm0(initial: 'db:404', remembered: 'db:1');
      await vm.reload();
      expect(vm.selectedId, 'db:1');
      vm = vm0(initial: 'db:404', remembered: 'db:405');
      await vm.reload();
      expect(vm.selectedId, 'db:2');
    });

    test('利用者が選ぶと、画面ごとの選択として通知する(自動で選んだときは通知しない)', () async {
      final chosen = <(String, String)>[];
      final vm = vm0(onChosen: (p, id) => chosen.add((p, id)));
      await vm.reload();
      expect(chosen, isEmpty);
      await vm.choose('db:1');
      expect(chosen, [('/e/order', 'db:1')]);
      expect(vm.template!.name, '詳細版');
      // 提供元のデータが、プレビューの値になる
      expect(vm.resolver!.textOf(vm.template!.elementById('e3')!), '受注の画面の顧客');
    });

    test('標準にする: 管理者だけ・DB のレポートだけ・まだ標準でないものだけ。切り替えたあと、一覧が更新される', () async {
      var vm = vm0(canManage: false);
      await vm.reload();
      await vm.choose('db:1');
      expect(vm.actSetStandard.canExecute, isFalse, reason: '管理者でない');
      vm = vm0(canManage: true);
      await vm.reload();
      expect(vm.actSetStandard.canExecute, isFalse, reason: 'すでに標準');
      await vm.choose('bundled:order');
      expect(vm.actSetStandard.canExecute, isFalse, reason: '同梱は標準にできない');
      await vm.choose('db:1');
      expect(vm.actSetStandard.canExecute, isTrue);
      await vm.setStandard();
      expect(vm.notice, ReportNotice.standardChanged);
      expect(vm.reports.where((r) => r.isStandard).map((r) => r.id), ['db:1']);
      expect(vm.selectedId, 'db:1');
      expect(vm.actSetStandard.canExecute, isFalse);
      expect(gateway.setDefaultCalls, 1);
    });
  });

  group('画面から帳票を出す(契約・ルート・画面)', () {
    test('遷移先: 画面のパス・レポート・画面の条件を、クエリにして渡す', () {
      const module = ReportModule();
      final d = reportDestinationFor('/e/order', reportId: 'db:2', params: {'status': 'open', 'from': '2026-12-01'});
      expect(
        module.locationOf(d),
        '/report?path=%2Fe%2Forder&id=db%3A2&p.status=open&p.from=2026-12-01',
      );
      expect(module.locationOf(reportDestinationFor('/e/order')), '/report?path=%2Fe%2Forder');
      expect(module.locationOf(reportDestination), '/report');
    });

    test('提供元の登録簿: 同じ画面の重複は登録できない', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(reportDataProviderRegistryProvider.notifier).register('/e/order', _OrderData());
      expect(c.read(reportDataProviderRegistryProvider).keys, ['/e/order']);
      expect(
        () => c.read(reportDataProviderRegistryProvider.notifier).register('/e/order', _OrderData()),
        throwsArgumentError,
      );
    });

    testWidgets('画面: 画面のレポートの一覧(標準の印)・画面のデータのプレビュー・選択を覚える・標準にする', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1700, 1100);
      addTearDown(tester.view.reset);
      final data = _OrderData();
      final storage = InMemorySettingsStorage();
      final container = ProviderContainer(
        overrides: [
          settingsStorageProvider.overrideWithValue(storage),
          reportMasterGatewayProvider.overrideWithValue(gateway),
          reportBundledStandardsProvider.overrideWithValue({'/e/order': _bundled()}),
          reportCanManageProvider.overrideWithValue(true),
          reportFontsProvider.overrideWithValue(_fonts),
          reportPdfSaverProvider.overrideWithValue(_Saver()),
          reportPrinterProvider.overrideWithValue(_Printer()),
        ],
      );
      addTearDown(container.dispose);
      container.read(reportDataProviderRegistryProvider.notifier).register('/e/order', data);
      container.read(reportSettingsAutoSaveProvider);
      final router = GoRouter(
        routes: const ReportModule().routes,
        initialLocation: '/report?path=%2Fe%2Forder&p.status=open',
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router, builder: (c, child) => Scaffold(body: child)),
        ),
      );
      await tester.pumpAndSettle();
      // 一覧: 画面の標準 → コード順 → 同梱。標準の印
      expect(find.text('画面: /e/order'), findsOneWidget);
      expect(find.text('受注一覧(標準)'), findsOneWidget);
      expect(find.text('標準'), findsOneWidget);
      expect(find.text('受注(同梱の標準)'), findsOneWidget);
      expect(find.text('同梱'), findsOneWidget);
      // 標準のレポートに、画面のデータが差さっている(条件も渡る)
      expect(find.text('標準版'), findsOneWidget);
      expect(find.text('受注の画面の顧客'), findsOneWidget);
      expect(data.last!.params, {'status': 'open'});
      // 別のレポートを選ぶと、画面ごとに覚える(設定に保存される)
      await tester.tap(find.byKey(const ValueKey('report-db:1')));
      await tester.pumpAndSettle();
      expect(find.text('詳細版'), findsOneWidget);
      expect(container.read(reportSelectionProvider), {'/e/order': 'db:1'});
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      // 標準にする(管理者)
      await tester.tap(find.text('この画面の標準にする'));
      await tester.pumpAndSettle();
      expect(find.textContaining('標準のレポートを切り替えました'), findsOneWidget);
      expect(find.text('標準'), findsOneWidget);
      expect((await gateway.listForScreen('/e/order')).where((e) => e.isDefault).single.id, '1');
    });
  });

  test('選択の記憶の保存と復元(settings_keeper)', () async {
    final storage = InMemorySettingsStorage();
    ProviderContainer make() {
      final c = ProviderContainer(overrides: [settingsStorageProvider.overrideWithValue(storage)]);
      addTearDown(c.dispose);
      return c;
    }

    final a = make();
    a.read(reportSettingsAutoSaveProvider);
    a.read(reportSelectionProvider.notifier).select('/e/order', 'db:1');
    a.read(reportSelectionProvider.notifier).select('/e/purchase', 'bundled:x');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final b = make();
    await b.read(settingsKeeperProvider).restore(b.read(reportSettingsOriginatorProvider));
    expect(b.read(reportSelectionProvider), {'/e/order': 'db:1', '/e/purchase': 'bundled:x'});
  });
}
