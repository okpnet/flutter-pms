// supply_inspectable_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/supply_inspectable_page/supply_inspectable_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SupplyInspectablePageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SupplyInspectablePageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VSupplyInspectableFilter', {
    'transVisiterId': FlatFilterPath([], 'transVisiterId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'itemId': FlatFilterPath([], 'itemId'),
    'itemCode': FlatFilterPath([], 'itemCode'),
    'quantity': FlatFilterPath([], 'quantity'),
    'transSupplyDetailId': FlatFilterPath([], 'transSupplyDetailId'),
    'transOrderDetailId': FlatFilterPath([], 'transOrderDetailId'),
    'transPurchaseDetailId': FlatFilterPath([], 'transPurchaseDetailId'),
  });
}
