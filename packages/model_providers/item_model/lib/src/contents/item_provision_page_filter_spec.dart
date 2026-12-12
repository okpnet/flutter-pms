// item_provision_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/item_provision_page/item_provision_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(ItemProvisionPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class ItemProvisionPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('MstrItemProvisionFilter', {
    'mstrItemProvisionId': FlatFilterPath([], 'mstrItemProvisionId'),
    'infoProvisionId': FlatFilterPath([], 'infoProvisionId'),
    'mstrItemId': FlatFilterPath([], 'mstrItemId'),
    'startAt': FlatFilterPath([], 'startAt'),
    'stopAt': FlatFilterPath([], 'stopAt'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
