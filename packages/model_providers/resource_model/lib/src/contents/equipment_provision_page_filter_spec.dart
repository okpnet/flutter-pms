// equipment_provision_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/equipment_provision_page/equipment_provision_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(EquipmentProvisionPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class EquipmentProvisionPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('MstrEquipmentProvisionFilter', {
    'mstrEquipmentProvisionId': FlatFilterPath([], 'mstrEquipmentProvisionId'),
    'infoProvisionId': FlatFilterPath([], 'infoProvisionId'),
    'mstrEquipmentId': FlatFilterPath([], 'mstrEquipmentId'),
    'startAt': FlatFilterPath([], 'startAt'),
    'stopAt': FlatFilterPath([], 'stopAt'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
