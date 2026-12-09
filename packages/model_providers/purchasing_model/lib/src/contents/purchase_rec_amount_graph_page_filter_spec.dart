// purchase_rec_amount_graph_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/purchase_rec_amount_graph_page/purchase_rec_amount_graph_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(PurchaseRecAmountGraphPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class PurchaseRecAmountGraphPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VPurchaseRecAmountFilter', {
    'transPurchaseRecId': FlatFilterPath([], 'transPurchaseRecId'),
    'receiveAt': FlatFilterPath([], 'receiveAt'),
    'amountBase': FlatFilterPath([], 'amountBase'),
    'provisional': FlatFilterPath([], 'provisional'),
  });
}
