// complaint_kind_cost_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/complaint_kind_cost_page/complaint_kind_cost_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ComplaintKindCostPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ComplaintKindCostPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VComplaintKindCostFilter', {
    'complaintKindId': FlatFilterPath([], 'complaintKindId'),
    'transComplaintId': FlatFilterPath([], 'transComplaintId'),
    'occurentAt': FlatFilterPath([], 'occurentAt'),
    'kindName': FlatFilterPath([], 'kindName'),
    'costBase': FlatFilterPath([], 'costBase'),
    'hasCost': FlatFilterPath([], 'hasCost'),
    'estimated': FlatFilterPath([], 'estimated'),
  });
}
