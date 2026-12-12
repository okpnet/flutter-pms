// inspection_report_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/inspection_report_page/inspection_report_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(InspectionReportPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class InspectionReportPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransInspectionReportFilter', {
    'transInspectionReportId': FlatFilterPath([], 'transInspectionReportId'),
    'transInspectRecordId': FlatFilterPath([], 'transInspectRecordId'),
    'transInspectSchDetailId': FlatFilterPath([], 'transInspectSchDetailId'),
    'mstrReportId': FlatFilterPath([], 'mstrReportId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
