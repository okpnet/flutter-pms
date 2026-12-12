// equipment_lent_page_filter_spec.dart
//
// このファイルは gen_filter_spec が生成した検索条件の対応表です。直接編集しないでください。
// graphql/equipment_lent_page/equipment_lent_page_read.graphql の選択経路から、平坦化キー -> Filterの経路を作る。
// 使い方: FlatFilterConverter(EquipmentLentPageFilterSpec.spec).convert(平坦なMap, variables: {...})
import 'package:pms_graphql/pms_graphql.dart';

abstract class EquipmentLentPageFilterSpec {
  static const FlatFilterSpec spec = FlatFilterSpec('TransEquipmentLentFilter', {
    'transEquipmentLentId': FlatFilterPath([], 'transEquipmentLentId'),
    'equipmentId': FlatFilterPath([], 'equipmentId'),
    'staffId': FlatFilterPath([], 'staffId'),
    'lentAt': FlatFilterPath([], 'lentAt'),
    'returnStaffId': FlatFilterPath([], 'returnStaffId'),
    'returnAt': FlatFilterPath([], 'returnAt'),
    'symbol': FlatFilterPath([], 'symbol'),
    'remarks': FlatFilterPath([], 'remarks'),
    'updateAt': FlatFilterPath([], 'updateAt'),
    'remove': FlatFilterPath([], 'remove'),
  });
}
