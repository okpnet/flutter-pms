// mrp_unreflected_root_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/mrp_unreflected_root_page/mrp_unreflected_root_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(MrpUnreflectedRootPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class MrpUnreflectedRootPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VPlanChangeUnreflectedFilter', {
    'transPlanChangeId': FlatFilterPath([], 'transPlanChangeId'),
    'changeAt': FlatFilterPath([], 'changeAt'),
    'rootTransOrderDetailId': FlatFilterPath([], 'rootTransOrderDetailId'),
    'rootSymbol': FlatFilterPath([], 'rootSymbol'),
  });
}
