// inventory_reserve_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/inventory_reserve_page/inventory_reserve_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(InventoryReservePageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class InventoryReservePageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VInventoryRequestFilter', {
    'transInventoryRequestId': FlatFilterPath([], 'transInventoryRequestId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'registerAt': FlatFilterPath([], 'registerAt'),
    'registerPlanAt': FlatFilterPath([], 'registerPlanAt'),
    'quantity': FlatFilterPath([], 'quantity'),
    'remarks': FlatFilterPath([], 'remarks'),
    'transVisiterId': FlatFilterPath([], 'transVisiterId'),
    'visiterSymbol': FlatFilterPath([], 'visiterSymbol'),
    'transResourcePlanId': FlatFilterPath([], 'transResourcePlanId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'transPurchaseDetailId': FlatFilterPath([], 'transPurchaseDetailId'),
    'transWorkPlanId': FlatFilterPath([], 'transWorkPlanId'),
    'fromPurchase': FlatFilterPath([], 'fromPurchase'),
    'fromProduction': FlatFilterPath([], 'fromProduction'),
    'applied': FlatFilterPath([], 'applied'),
  });
}
