// sim_candidate_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/sim_candidate_page/sim_candidate_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SimCandidatePageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SimCandidatePageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('SimCandidateFilter', {
    'simCandidateId': FlatFilterPath([], 'simCandidateId'),
    'simRunId': FlatFilterPath([], 'simRunId'),
    'itemId': FlatFilterPath([], 'itemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'express': FlatFilterPath([], 'express'),
    'desiredDue': FlatFilterPath([], 'desiredDue'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
