// shipping_record_ledger_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/shipping_record_ledger_page/shipping_record_ledger_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ShippingRecordLedgerPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ShippingRecordLedgerPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VShippingRecordAmountFilter', {
    'transShippingOrderDetailRecordId': FlatFilterPath([], 'transShippingOrderDetailRecordId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'customerId': FlatFilterPath([], 'customerId'),
    'transOrderDetailId': FlatFilterPath([], 'transOrderDetailId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'shippingDate': FlatFilterPath([], 'shippingDate'),
    'shippingQuantity': FlatFilterPath([], 'shippingQuantity'),
    'currencySymbol': FlatFilterPath([], 'currencySymbol'),
    'amount': FlatFilterPath([], 'amount'),
    'amountBase': FlatFilterPath([], 'amountBase'),
    'provisional': FlatFilterPath([], 'provisional'),
  });
}
