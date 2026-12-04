/// 会社情報機能の契約。ダッシュボードの集計値の元など、他の機能・アプリが使う型だけを公開する。
library;

export 'src/dashboard/staff_count_metric_source.dart'
    show StaffCountMetricSource, staffCountMetricSource;
export 'src/page/approval_defaults_destination.dart';
export 'src/page/approval_steps_destination.dart';

export 'src/dashboard/organization_graph_sources.dart'
    show
        StaffCapabilityGraphSource,
        staffCapabilityPanels,
        organizationGraphSources;
