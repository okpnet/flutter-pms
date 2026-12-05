// complaint_rate_item_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/complaint_rate_item_page/complaint_rate_item_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ComplaintRateItemPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ComplaintRateItemPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VComplaintRateItemFilter', {
    'itemLineId': FlatFilterPath([], 'itemLineId'),
    'isPurchase': FlatFilterPath([], 'isPurchase'),
    'period': FlatFilterPath([], 'period'),
    'amountBase': FlatFilterPath([], 'amountBase'),
    'amountEstimated': FlatFilterPath([], 'amountEstimated'),
    'hasComplaint': FlatFilterPath([], 'hasComplaint'),
    'complaintCount': FlatFilterPath([], 'complaintCount'),
    'complaintCostBase': FlatFilterPath([], 'complaintCostBase'),
  });
}
