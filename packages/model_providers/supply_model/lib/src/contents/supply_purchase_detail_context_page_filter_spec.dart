// supply_purchase_detail_context_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/supply_purchase_detail_context_page/supply_purchase_detail_context_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SupplyPurchaseDetailContextPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SupplyPurchaseDetailContextPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransPurchaseDetailFilter', {
    'transPurchaseDetailId': FlatFilterPath([], 'transPurchaseDetailId'),
    'transPurchaseId': FlatFilterPath([], 'transPurchaseId'),
    'itemId': FlatFilterPath([], 'itemId'),
  });
}
