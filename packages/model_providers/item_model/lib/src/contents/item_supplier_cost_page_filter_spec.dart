// item_supplier_cost_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/item_supplier_cost_page/item_supplier_cost_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ItemSupplierCostPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ItemSupplierCostPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VItemSupplierCostFilter', {
    'mstrItemSupplierId': FlatFilterPath([], 'mstrItemSupplierId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'supplierId': FlatFilterPath([], 'supplierId'),
    'priority': FlatFilterPath([], 'priority'),
    'mstrCurrencyId': FlatFilterPath([], 'mstrCurrencyId'),
    'currencyCode': FlatFilterPath([], 'currencyCode'),
    'currencySymbol': FlatFilterPath([], 'currencySymbol'),
    'cost': FlatFilterPath([], 'cost'),
    'rate': FlatFilterPath([], 'rate'),
    'provisional': FlatFilterPath([], 'provisional'),
    'costBase': FlatFilterPath([], 'costBase'),
    'symbol': FlatFilterPath([], 'symbol'),
  });
}
