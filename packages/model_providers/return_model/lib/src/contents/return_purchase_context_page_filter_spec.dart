// return_purchase_context_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/return_purchase_context_page/return_purchase_context_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ReturnPurchaseContextPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ReturnPurchaseContextPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransPurchaseFilter', {
    'transPurchaseId': FlatFilterPath([], 'transPurchaseId'),
    'stakeholderId': FlatFilterPath([], 'stakeholderId'),
  });
}
