// work_plan_efficiency_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/work_plan_efficiency_page/work_plan_efficiency_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(WorkPlanEfficiencyPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class WorkPlanEfficiencyPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VWorkPlanEfficiencyFilter', {
    'transWorkPlanId': FlatFilterPath([], 'transWorkPlanId'),
    'period': FlatFilterPath([], 'period'),
    'workQuantity': FlatFilterPath([], 'workQuantity'),
    'goodQuantity': FlatFilterPath([], 'goodQuantity'),
    'workSeconds': FlatFilterPath([], 'workSeconds'),
    'reworkSeconds': FlatFilterPath([], 'reworkSeconds'),
    'productiveSeconds': FlatFilterPath([], 'productiveSeconds'),
  });
}
