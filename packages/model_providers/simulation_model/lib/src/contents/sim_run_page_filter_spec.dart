// sim_run_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/sim_run_page/sim_run_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SimRunPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SimRunPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('SimRunFilter', {
    'simRunId': FlatFilterPath([], 'simRunId'),
    'runAt': FlatFilterPath([], 'runAt'),
    'mrpPreview': FlatFilterPath([], 'mrpPreview'),
    'horizonDays': FlatFilterPath([], 'horizonDays'),
    'trials': FlatFilterPath([], 'trials'),
    'seed': FlatFilterPath([], 'seed'),
    'answerDue': FlatFilterPath([], 'answerDue'),
    'transMrpRunId': FlatFilterPath([], 'transMrpRunId'),
    'summary': FlatFilterPath([], 'summary'),
    'staffId': FlatFilterPath([], 'staffId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
