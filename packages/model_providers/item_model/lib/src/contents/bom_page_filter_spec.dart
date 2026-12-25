// bom_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/bom_page/bom_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(BomPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class BomPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('MstrItemTreeFilter', {
    'mstrItemTreeId': FlatFilterPath([], 'mstrItemTreeId'),
    'mstrItemId': FlatFilterPath([], 'mstrItemId'),
    'parentMstrItemId': FlatFilterPath([], 'parentMstrItemId'),
    'code': FlatFilterPath([], 'code'),
    'quantity': FlatFilterPath([], 'quantity'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
