/// 帳票の出力(帳票の定義を選び、データを差し込んでプレビューし、PDF にする)。実装の入口(アプリだけが読み込む)。
///
/// 公開は [ReportModule] と、アプリが差し込む窓口(取得元・保存先・フォント)。他の機能・アプリが使う契約は `report_api.dart`。
library;

export 'src/report_module.dart' show ReportModule, reportFeature;
export 'src/report_print_view_model.dart' show ReportNotice, ReportPrintViewModel;
export 'src/master/graphql_report_master_gateway.dart' show GraphqlReportMasterGateway;
export 'src/master/report_master.dart'
    show
        BundledReportDefinition,
        IReportMasterGateway,
        InMemoryReportMasterGateway,
        MasterReportSource,
        ReportMasterEntry;
export 'src/report_services.dart'
    show
        FilePickerReportPdfSaver,
        IReportPdfSaver,
        ReportPreviewBuilder,
        ReportSettingsOriginator,
        reportAppPrinterProvider,
        reportBundledStandardsProvider,
        reportCanManageProvider,
        reportMasterGatewayProvider,
        reportSelectionProvider,
        reportSourceFactoryProvider,
        reportFontsProvider,
        reportPdfSaverProvider,
        reportPreviewBuilderProvider,
        reportPrinterProvider,
        reportSettingsAutoSaveProvider,
        reportSettingsOriginatorProvider,
        reportSourceProvider;
export 'src/report_source.dart'
    show BundledReportSource, IReportSource, ReportBundle, ReportSummary;
