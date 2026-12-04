/// 生産計画の契約(遷移先・命令の型)。他の機能・アプリはこちらだけを読み込む。
/// 実装(画面・ハンドラ)は `production_plan.dart` 側にあり、ここからは参照しない。
library;

export 'src/mrp/mrp_destinations.dart';
export 'src/dashboard/work_plan_compliance_metric_source.dart'
    show WorkPlanComplianceMetricSource, productionPlanMetricSources;

export 'src/dashboard/production_plan_graph_sources.dart'
    show WorkPlanGraphRow, workPlanProgressContent, productionPlanGraphSources;
