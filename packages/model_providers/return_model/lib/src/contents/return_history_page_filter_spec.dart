// return_history_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/return_history_page/return_history_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ReturnHistoryPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ReturnHistoryPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VReturnHistoryFilter', {
    'transReturnDetailId': FlatFilterPath([], 'transReturnDetailId'),
    'transReturnId': FlatFilterPath([], 'transReturnId'),
    'code': FlatFilterPath([], 'code'),
    'returnAt': FlatFilterPath([], 'returnAt'),
    'returnKindId': FlatFilterPath([], 'returnKindId'),
    'receive': FlatFilterPath([], 'receive'),
    'stakeholderId': FlatFilterPath([], 'stakeholderId'),
    'transOrderId': FlatFilterPath([], 'transOrderId'),
    'transPurchaseId': FlatFilterPath([], 'transPurchaseId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'replacement': FlatFilterPath([], 'replacement'),
    'reason': FlatFilterPath([], 'reason'),
    'symbol': FlatFilterPath([], 'symbol'),
  });
}
