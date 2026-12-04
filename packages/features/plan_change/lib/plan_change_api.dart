/// 計画変更の契約(ダッシュボードのグラフの元)。他の機能・アプリはこちらだけを読み込む。
/// 実装(画面・ハンドラ)は `plan_change.dart` 側にあり、ここからは参照しない。
library;

export 'src/dashboard/plan_change_graph_sources.dart'
    show PlanChangeGraphRow, planChangeContent, planChangeGraphSources;
