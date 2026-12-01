// report_for_screen_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/report_for_screen_page/report_for_screen_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ReportForScreenPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ReportForScreenPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VReportForScreenFilter', {
    'mstrReportId': FlatFilterPath([], 'mstrReportId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'code': FlatFilterPath([], 'code'),
    'isDefault': FlatFilterPath([], 'isDefault'),
    'isRecord': FlatFilterPath([], 'isRecord'),
    'revision': FlatFilterPath([], 'revision'),
    'infoAccessPathId': FlatFilterPath([], 'infoAccessPathId'),
    'usecasePath': FlatFilterPath([], 'usecasePath'),
    'labels||sharedAppellationsId': FlatFilterPath([FilterStep('sharedAppellationByNames')], 'sharedAppellationsId'),
    'labels||sharedDictionaryBySharedDictionaryNameId||sharedDictionaryId': FlatFilterPath([FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId')], 'sharedDictionaryId'),
    'labels||sharedDictionaryBySharedDictionaryNameId||value||dictionaryValue': FlatFilterPath([FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId'), FilterStep.many('sharedDictionaryValuesBySharedDictionaryId', {'sharedLanguageCodeId': 'languageCodeId'})], 'dictionaryValue'),
    'transFileId': FlatFilterPath([], 'transFileId'),
    'fileName': FlatFilterPath([], 'fileName'),
    'fileMediaType': FlatFilterPath([], 'fileMediaType'),
    'hasFile': FlatFilterPath([], 'hasFile'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
  });
}
