// scan_purchase_skip_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/scan_purchase_skip_page/scan_purchase_skip_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ScanPurchaseSkipPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ScanPurchaseSkipPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransWorkPlanFilter', {
    'transWorkPlanId': FlatFilterPath([], 'transWorkPlanId'),
    'transPurchaseDetailId': FlatFilterPath([], 'transPurchaseDetailId'),
    'skip||transWorkPlanId': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'transWorkPlanId'),
    'skip||skippedBefore': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedBefore'),
    'skip||skippedCount': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedCount'),
    'skip||skippedSymbols': FlatFilterPath([FilterStep('vWorkPlanSkipByTransWorkPlanId')], 'skippedSymbols'),
  });
}
