// operations_plan_unreserved_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/operations_plan_unreserved_page/operations_plan_unreserved_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(OperationsPlanUnreservedPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class OperationsPlanUnreservedPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VOperationsPlanUnreservedFilter', {
    'transOperationsPlanId': FlatFilterPath([], 'transOperationsPlanId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'mstrItemId': FlatFilterPath([], 'mstrItemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'reserved': FlatFilterPath([], 'reserved'),
    'unreserved': FlatFilterPath([], 'unreserved'),
  });
}
