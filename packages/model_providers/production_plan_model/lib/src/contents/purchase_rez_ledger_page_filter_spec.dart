// purchase_rez_ledger_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/purchase_rez_ledger_page/purchase_rez_ledger_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(PurchaseRezLedgerPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class PurchaseRezLedgerPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransPurchaseRezFilter', {
    'transPurchaseRezId': FlatFilterPath([], 'transPurchaseRezId'),
    'transPurchaseDetailId': FlatFilterPath([], 'transPurchaseDetailId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
  });
}
