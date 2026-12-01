import 'dart:io';
import 'dart:typed_data';

import 'package:feature_shared/feature_shared.dart' show entityReportRequestsProvider, entityReportStoreKey;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_pdf/markdown_pdf.dart' show loadBundledPdfFonts;
import 'package:report_print/report_print.dart';
import 'package:report_template/report_template.dart';
import 'package:settings_keeper/settings_keeper.dart';

import '../report_api.dart';
import 'entity/entity_report.dart';
import 'master/report_master.dart';
import 'report_source.dart';

/// 帳票の取得元。既定は組み込みの見本。アプリが、本物の取得元(DB・ファイルなど)に差し替える。
final reportSourceProvider = Provider<IReportSource>(
  (ref) => const BundledReportSource(),
);

/// レポートマスタの窓口(DB・PocketBase)。既定はメモリ上の空(DB に接続しないとき、画面の標準は同梱の標準だけ)。
/// アプリが、本物(GraphQL + PocketBase)に差し替える。
final reportMasterGatewayProvider = Provider<IReportMasterGateway>(
  (ref) => InMemoryReportMasterGateway(),
);

/// 同梱の標準(アクセスパス → 帳票)。DB に標準が無い画面は、これを標準として出す。アプリ・機能が差し込む。
final reportBundledStandardsProvider = Provider<Map<String, BundledReportDefinition>>(
  (ref) => const {},
);

/// レポートの管理(標準にする)ができるか。既定は false。アプリが、管理者かどうかで差し込む。
final reportCanManageProvider = Provider<bool>((ref) => false);

/// 取得元を作る関数。画面(アクセスパス)なし = 組み込みの見本。あり = その画面のレポート
/// (**DB の標準 > 同梱の標準**。データは、画面が登録した提供元 [IReportDataProvider])。テストで差し替える。
final reportSourceFactoryProvider =
    Provider<IReportSource Function(String? accessPath, Map<String, String> params, {bool record})>((ref) {
      return (accessPath, params, {bool record = false}) {
        if (accessPath == null || accessPath.isEmpty) return ref.read(reportSourceProvider);
        // 台帳から出す帳票(台帳の「帳票」ボタンが入れた要求)は、台帳の列で作る同梱の標準と、台帳の行を提供元にする
        final scope = entityReportStoreKey(accessPath, record: record);
        final entity = ref.read(entityReportRequestsProvider)[scope];
        final provider =
            ref.read(reportDataProviderRegistryProvider)[scope] ??
            (entity == null ? null : EntityReportDataProvider(entity));
        return MasterReportSource(
          accessPath: accessPath,
          gateway: ref.read(reportMasterGatewayProvider),
          record: record,
          bundled:
              ref.read(reportBundledStandardsProvider)[scope] ??
              (entity == null ? null : entityBundledReport(entity)),
          params: params,
          inputBuilder: provider == null
              ? null
              : (template, params) => provider.input(
                  ReportDataRequest(accessPath: accessPath, template: template, params: params, record: record),
                ),
          catalogBuilder: provider is! IReportDataCatalogProvider
              ? null
              : (template, params) => (provider as IReportDataCatalogProvider).catalog(
                  ReportDataRequest(accessPath: accessPath, template: template, params: params, record: record),
                ),
        );
      };
    });

/// 画面ごとに、利用者が最後に選んだレポート(アクセスパス → 一覧の id)。端末のローカル設定として保存する。
final reportSelectionProvider = NotifierProvider<ReportSelectionNotifier, Map<String, String>>(
  ReportSelectionNotifier.new,
);

class ReportSelectionNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void select(String accessPath, String reportId) {
    if (state[accessPath] == reportId) return;
    state = {...state, accessPath: reportId};
  }

  void replaceAll(Map<String, String> all) => state = Map.unmodifiable(all);
}

/// PDF の保存先を選んで書く窓口。既定は OS のダイアログ。テスト・example で差し替える。
abstract interface class IReportPdfSaver {
  /// 保存先を選んで書き、書いたパスを返す(取り消しは null)。
  Future<String?> save({required String fileName, required Uint8List bytes});
}

class FilePickerReportPdfSaver implements IReportPdfSaver {
  const FilePickerReportPdfSaver();

  @override
  Future<String?> save({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(fileName: fileName, bytes: bytes);
    if (uri == null) return null;
    final path = uri.toFilePath();
    // デスクトップでは、ファイル選択が保存先のパスを返すだけで、中身を書かない版がある。書かれていなければ、ここで書く
    if (!kIsWeb) {
      final file = File(path);
      if (!file.existsSync() || file.lengthSync() != bytes.length) {
        await file.writeAsBytes(bytes, flush: true);
      }
    }
    return path;
  }
}

final reportPdfSaverProvider = Provider<IReportPdfSaver>(
  (ref) => const FilePickerReportPdfSaver(),
);

/// PDF に埋め込むフォントを読む関数。既定は `markdown_pdf` 同梱の日本語フォント(1 回読んで使い回す)。
final reportFontsProvider = Provider<Future<ReportFonts> Function()>((ref) {
  Future<ReportFonts>? cached;
  return () => cached ??= loadBundledPdfFonts().then(
    (f) => ReportFonts(regular: f.regular, bold: f.bold),
  );
});

/// 印刷の窓口(印刷ダイアログ・ダイレクト印刷・プリンタの一覧)。既定は `printing` ライブラリ。テストで差し替える。
final reportPrinterProvider = Provider<IReportPrinter>(
  (ref) => const PrintingReportPrinter(),
);

/// 印刷プレビューの画面の作り方。既定は `printing` の `PdfPreview`。テストで差し替える(プラグインを使わない)。
typedef ReportPreviewBuilder =
    Widget Function(BuildContext context, Uint8List pdf, String documentName);

final reportPreviewBuilderProvider = Provider<ReportPreviewBuilder>(
  (ref) => (context, pdf, name) =>
      ReportPdfPreview(pdf: pdf, documentName: name),
);

/// **アプリが指定するダイレクト印刷のプリンタ**の名前(空は指定なし)。
///
/// ダイレクト印刷のプリンタは、アプリの指定 > 帳票の共通部の指定 > 既定のプリンタ の順で決まる([PrinterResolver])。
/// 値は端末のローカル設定として保存・復元する([ReportSettingsOriginator])。`pms_app`・`pms_app_example` は、
/// 起動時に復元して保存を始め、帳票の画面で選べる。コードから指定するときは、`ProviderScope` の上書き
/// (`reportAppPrinterProvider.overrideWith(...)`)または `notifier.set(...)`。
final reportAppPrinterProvider = NotifierProvider<ReportAppPrinterNotifier, String>(
  ReportAppPrinterNotifier.new,
);

class ReportAppPrinterNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String name) => state = name.trim();
}

/// ダイレクト印刷の指定を、保存・復元する持ち主(`settings_keeper`)。保存先は知らない(アプリが選ぶ)。
class ReportSettingsOriginator implements SettingsOriginator {
  ReportSettingsOriginator(this._ref);

  final Ref _ref;

  static const key = 'report_settings';
  static const version = 1;

  @override
  String get settingsKey => key;

  @override
  SettingsMemento createMemento() => SettingsMemento(
    key: key,
    version: version,
    values: {
      'appPrinter': _ref.read(reportAppPrinterProvider),
      'selected': _ref.read(reportSelectionProvider),
    },
  );

  @override
  void restoreFrom(SettingsMemento memento) {
    final name = memento.values['appPrinter'];
    _ref
        .read(reportAppPrinterProvider.notifier)
        .set(name is String ? name : '');
    final selected = memento.values['selected'];
    _ref.read(reportSelectionProvider.notifier).replaceAll({
      if (selected is Map)
        for (final e in selected.entries)
          if (e.key is String && e.value is String) e.key as String: e.value as String,
    });
  }
}

final reportSettingsOriginatorProvider = Provider<ReportSettingsOriginator>(
  ReportSettingsOriginator.new,
);

/// 帳票の設定が変わるたびに保存する。アプリが起動時に一度読む(復元の後に読むこと)。
final reportSettingsAutoSaveProvider = Provider<void>((ref) {
  final keeper = ref.watch(settingsKeeperProvider);
  final originator = ref.watch(reportSettingsOriginatorProvider);
  ref.listen(reportAppPrinterProvider, (_, _) => keeper.save(originator));
  ref.listen(reportSelectionProvider, (_, _) => keeper.save(originator));
});
