// sim_run_detail_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/sim_run_detail_page/sim_run_detail_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SimRunDetailPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SimRunDetailPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('SimRunFilter', {
    'simRunId': FlatFilterPath([], 'simRunId'),
    'runAt': FlatFilterPath([], 'runAt'),
    'snapshot': FlatFilterPath([], 'snapshot'),
    'result': FlatFilterPath([], 'result'),
    'summary': FlatFilterPath([], 'summary'),
    'symbol': FlatFilterPath([], 'symbol'),
  });
}
