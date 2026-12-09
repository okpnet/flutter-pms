/// 品質管理の契約(遷移先の型)。他の機能・アプリはこちらだけを読み込む。
library;

export 'src/page/audit_run_destination.dart';
export 'src/page/audit_plan_destination.dart';
export 'src/page/complaint_register_destination.dart';
export 'src/dashboard/complaint_graph_sources.dart'
    show
        ComplaintKindGraphRow,
        ComplaintRateGraphRow,
        complaintParetoContent,
        complaintRateContent,
        complaintGraphSources;
export 'src/dashboard/rate_graph_sources.dart'
    show
        WorkEfficiencyGraphRow,
        ComplaintSeriesGraphRow,
        goodRateContent,
        operatingRateContent,
        complaintSeriesContent,
        rateGraphSources;
