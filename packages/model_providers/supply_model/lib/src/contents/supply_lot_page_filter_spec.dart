// supply_lot_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/supply_lot_page/supply_lot_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(SupplyLotPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class SupplyLotPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VVisiterValuationFilter', {
    'transVisiterId': FlatFilterPath([], 'transVisiterId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'itemId': FlatFilterPath([], 'itemId'),
    'itemCode': FlatFilterPath([], 'itemCode'),
    'quantity': FlatFilterPath([], 'quantity'),
    'held': FlatFilterPath([], 'held'),
    'externalOwned': FlatFilterPath([], 'externalOwned'),
    'transferred': FlatFilterPath([], 'transferred'),
    'evaluated': FlatFilterPath([], 'evaluated'),
  });
}
