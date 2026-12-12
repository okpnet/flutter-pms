// stock_status_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/stock_status_page/stock_status_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(StockStatusPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class StockStatusPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('VStockStatusFilter', {
    'transVisiterId': FlatFilterPath([], 'transVisiterId'),
    'symbol': FlatFilterPath([], 'symbol'),
    'mstrLocationId': FlatFilterPath([], 'mstrLocationId'),
    'transContainerId': FlatFilterPath([], 'transContainerId'),
    'mstrItemId': FlatFilterPath([], 'mstrItemId'),
    'quantity': FlatFilterPath([], 'quantity'),
    'safety': FlatFilterPath([], 'safety'),
    'reserved': FlatFilterPath([], 'reserved'),
    'available': FlatFilterPath([], 'available'),
  });
}
