// supply_order_context_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/supply_order_context_page/supply_order_context_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SupplyOrderContextPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SupplyOrderContextPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransOrderFilter', {
    'transOrderId': FlatFilterPath([], 'transOrderId'),
    'stakeholderId': FlatFilterPath([], 'stakeholderId'),
  });
}
