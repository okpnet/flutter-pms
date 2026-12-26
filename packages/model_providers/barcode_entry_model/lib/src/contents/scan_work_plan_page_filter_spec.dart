// scan_work_plan_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/scan_work_plan_page/scan_work_plan_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ScanWorkPlanPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ScanWorkPlanPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransWorkPlanFilter', {
    'transWorkPlanId': FlatFilterPath([], 'transWorkPlanId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'sequence': FlatFilterPath([], 'sequence'),
    'registrable||transWorkPlanId': FlatFilterPath([FilterStep('vWorkPlanRegistrableByTransWorkPlanId')], 'transWorkPlanId'),
    'registrable||registrable': FlatFilterPath([FilterStep('vWorkPlanRegistrableByTransWorkPlanId')], 'registrable'),
    'registrable||stopped': FlatFilterPath([FilterStep('vWorkPlanRegistrableByTransWorkPlanId')], 'stopped'),
    'registrable||closed': FlatFilterPath([FilterStep('vWorkPlanRegistrableByTransWorkPlanId')], 'closed'),
    'skip||transWorkPlanId': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'transWorkPlanId'),
    'skip||skippedBefore': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedBefore'),
    'skip||skippedCount': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedCount'),
    'skip||skippedSymbols': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedSymbols'),
    'mstrTaskId': FlatFilterPath([], 'mstrTaskId'),
    'task||mstrTaskId': FlatFilterPath([FilterStep('mstrTaskByMstrTaskId')], 'mstrTaskId'),
    'task||labels||sharedAppellationsId': FlatFilterPath([FilterStep('mstrTaskByMstrTaskId'), FilterStep('sharedAppellationByNames')], 'sharedAppellationsId'),
    'task||labels||sharedDictionaryBySharedDictionaryNameId||sharedDictionaryId': FlatFilterPath([FilterStep('mstrTaskByMstrTaskId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId')], 'sharedDictionaryId'),
    'task||labels||sharedDictionaryBySharedDictionaryNameId||value||dictionaryValue': FlatFilterPath([FilterStep('mstrTaskByMstrTaskId'), FilterStep('sharedAppellationByNames'), FilterStep('sharedDictionaryBySharedDictionaryNameId'), FilterStep.many('sharedDictionaryValuesBySharedDictionaryId', {'sharedLanguageCodeId': 'languageCodeId'})], 'dictionaryValue'),
    'transOperationsPlanId': FlatFilterPath([], 'transOperationsPlanId'),
    'operationsPlan||transOperationsPlanId': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId')], 'transOperationsPlanId'),
    'operationsPlan||quantity': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId')], 'quantity'),
    'operationsPlan||transResourcePlanId': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId')], 'transResourcePlanId'),
    'operationsPlan||resourcePlan||transResourcePlanId': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId'), FilterStep('transResourcePlanByTransResourcePlanId')], 'transResourcePlanId'),
    'operationsPlan||resourcePlan||itemId': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId'), FilterStep('transResourcePlanByTransResourcePlanId')], 'itemId'),
    'operationsPlan||resourcePlan||itemHistoryId': FlatFilterPath([FilterStep('transOperationsPlanByTransOperationsPlanId'), FilterStep('transResourcePlanByTransResourcePlanId')], 'itemHistoryId'),
  });
}
