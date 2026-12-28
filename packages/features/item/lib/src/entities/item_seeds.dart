// 生成物(tools/entity_gen/gen.js)。直接編集しない。
import 'package:entity_screens/entity_screens.dart';

/// 品目のサンプルデータ(架空の値)。参照は参照先の id(UUID の文字列)。
const Map<String, List<EntityRecord>> itemSeeds = {
  'itemkind': [
    EntityRecord(
      id: '6db36508-0000-4000-8000-000000000001',
      values: {
        'code': 'PRD',
        'name': '製品',
        'pronunciation': 'セイヒン',
        'nickname': '',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: '6db36508-0000-4000-8000-000000000002',
      values: {
        'code': 'SEM',
        'name': '半製品',
        'pronunciation': 'ハンセイヒン',
        'nickname': '',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: '6db36508-0000-4000-8000-000000000003',
      values: {
        'code': 'MAT',
        'name': '原材料',
        'pronunciation': 'ゲンザイリョウ',
        'nickname': '',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: '6db36508-0000-4000-8000-000000000004',
      values: {
        'code': 'PUR',
        'name': '購入部品',
        'pronunciation': 'コウニュウブヒン',
        'nickname': '',
        'remarks': '',
      },
    ),
  ],
  'hscode': [
    EntityRecord(
      id: 'aea77409-0000-4000-8000-000000000001',
      values: {
        'code': '8466.93',
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'iso3166_3': '',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: 'aea77409-0000-4000-8000-000000000002',
      values: {
        'code': '7318.15',
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'iso3166_3': '',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: 'aea77409-0000-4000-8000-000000000003',
      values: {
        'code': '7326.90',
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'iso3166_3': '',
        'remarks': '',
      },
    ),
  ],
  'item': [
    EntityRecord(
      id: '9f3833e6-0000-4000-8000-000000000001',
      values: {
        'code': 'I-1000',
        'identification': 'ITE-001',
        'control_code': 'ITE-001',
        'label_code': 'ITE-001',
        'name': 'ユニットA',
        'pronunciation': 'ユニットエー',
        'nickname': '',
        'mstr_item_kind_id': '6db36508-0000-4000-8000-000000000001',
        'catalog_item': 'はい',
        'detail': '',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000004',
        'remarks': '',
      },
    ),
    EntityRecord(
      id: '9f3833e6-0000-4000-8000-000000000002',
      values: {
        'code': 'I-1100',
        'identification': 'ITE-002',
        'control_code': 'ITE-002',
        'label_code': 'ITE-002',
        'name': 'ブラケット',
        'pronunciation': 'ブラケット',
        'nickname': '',
        'mstr_item_kind_id': '6db36508-0000-4000-8000-000000000002',
        'catalog_item': 'いいえ',
        'detail': '',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000004',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: '9f3833e6-0000-4000-8000-000000000003',
      values: {
        'code': 'I-1200',
        'identification': 'ITE-003',
        'control_code': 'ITE-003',
        'label_code': 'ITE-003',
        'name': 'シャフト',
        'pronunciation': 'シャフト',
        'nickname': '',
        'mstr_item_kind_id': '6db36508-0000-4000-8000-000000000002',
        'catalog_item': 'はい',
        'detail': '',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000004',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: '9f3833e6-0000-4000-8000-000000000004',
      values: {
        'code': 'I-1210',
        'identification': 'ITE-004',
        'control_code': 'ITE-004',
        'label_code': 'ITE-004',
        'name': '丸棒 SS400',
        'pronunciation': 'マルボウ エスエス400',
        'nickname': '',
        'mstr_item_kind_id': '6db36508-0000-4000-8000-000000000003',
        'catalog_item': 'いいえ',
        'detail': '',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000001',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000003',
    ),
    EntityRecord(
      id: '9f3833e6-0000-4000-8000-000000000005',
      values: {
        'code': 'I-1300',
        'identification': 'ITE-005',
        'control_code': 'ITE-005',
        'label_code': 'ITE-005',
        'name': 'ボルト M8×20',
        'pronunciation': 'ボルト エム8×20',
        'nickname': '',
        'mstr_item_kind_id': '6db36508-0000-4000-8000-000000000004',
        'catalog_item': 'はい',
        'detail': '',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000004',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
  ],
  'itemhs': [
    EntityRecord(
      id: '00bb7ffb-0000-4000-8000-000000000001',
      values: {'hs': 'aea77409-0000-4000-8000-000000000001'},
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: '00bb7ffb-0000-4000-8000-000000000002',
      values: {'hs': 'aea77409-0000-4000-8000-000000000003'},
      parentId: '9f3833e6-0000-4000-8000-000000000003',
    ),
    EntityRecord(
      id: '00bb7ffb-0000-4000-8000-000000000003',
      values: {'hs': 'aea77409-0000-4000-8000-000000000002'},
      parentId: '9f3833e6-0000-4000-8000-000000000005',
    ),
  ],
  'itemsizekind': [
    EntityRecord(
      id: 'e0debf2d-0000-4000-8000-000000000001',
      values: {
        'code': 'ITE-001',
        'pronunciation': '',
        'nickname': '',
        'names': 'サイズ区分名称1',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000001',
        'remarks': '全長・全幅・全高のうち最大の寸法',
      },
    ),
    EntityRecord(
      id: 'e0debf2d-0000-4000-8000-000000000002',
      values: {
        'code': 'ITE-002',
        'pronunciation': '',
        'nickname': '',
        'names': 'サイズ区分名称2',
        'shared_unit_id': 'e8b51a07-0000-4000-8000-000000000001',
        'remarks': '',
      },
    ),
  ],
  'itemsize': [
    EntityRecord(
      id: '1f455fe7-0000-4000-8000-000000000001',
      values: {
        'mstr_item_size_kind_id': 'e0debf2d-0000-4000-8000-000000000001',
        'detail': '',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000002',
    ),
    EntityRecord(
      id: '1f455fe7-0000-4000-8000-000000000002',
      values: {
        'mstr_item_size_kind_id': 'e0debf2d-0000-4000-8000-000000000002',
        'detail': '',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000003',
    ),
  ],
  'itempack': [
    EntityRecord(
      id: 'bd06615f-0000-4000-8000-000000000001',
      values: {
        'label': '木箱',
        'w': '450',
        'd': '300',
        'h': '200',
        'unit': 'e8b51a07-0000-4000-8000-000000000003',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
  ],
  'itemop': [
    EntityRecord(
      id: '03aeb8c1-0000-4000-8000-000000000001',
      values: {
        'control_code': 'ITE-001',
        'name': 'ユニットA 標準',
        'pronunciation': 'ユニットエー ヒョウジュン',
        'nickname': '',
        'mstr_operation_id': '533e8106-0000-4000-8000-000000000001',
        'detail': '',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: '03aeb8c1-0000-4000-8000-000000000002',
      values: {
        'control_code': 'ITE-002',
        'name': 'ブラケット 標準',
        'pronunciation': 'ブラケット ヒョウジュン',
        'nickname': '',
        'mstr_operation_id': '533e8106-0000-4000-8000-000000000002',
        'detail': '',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000002',
    ),
  ],
  'itemmaker': [
    EntityRecord(
      id: '18d80eda-0000-4000-8000-000000000001',
      values: {'maker': '北斗ファスナー', 'partno': 'BF-M8-20'},
      parentId: '9f3833e6-0000-4000-8000-000000000005',
    ),
  ],
  'itemoptask': [
    EntityRecord(
      id: 'c7d34ab0-0000-4000-8000-000000000001',
      values: {
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'sequence': '10',
        'default_interval': '45',
        'remarks': '',
      },
      parentId: '03aeb8c1-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: 'c7d34ab0-0000-4000-8000-000000000002',
      values: {
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'sequence': '20',
        'default_interval': '90',
        'remarks': '',
      },
      parentId: '03aeb8c1-0000-4000-8000-000000000001',
    ),
    EntityRecord(
      id: 'c7d34ab0-0000-4000-8000-000000000003',
      values: {
        'mstr_item_id': '9f3833e6-0000-4000-8000-000000000001',
        'sequence': '30',
        'default_interval': '20',
        'remarks': '',
      },
      parentId: '03aeb8c1-0000-4000-8000-000000000001',
    ),
  ],
  'itemsupplier': [
    EntityRecord(
      id: '15863b3e-0000-4000-8000-000000000001',
      values: {
        'supplier': '9c2cec53-0000-4000-8000-000000000004',
        'days': '5',
        'lot': '100',
        'cost': '180',
        'asking': '',
        'currency_symbol': '',
        'cost_base': '',
        'rate_provisional': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000004',
    ),
    EntityRecord(
      id: '15863b3e-0000-4000-8000-000000000002',
      values: {
        'supplier': '9c2cec53-0000-4000-8000-000000000005',
        'days': '7',
        'lot': '200',
        'cost': '',
        'asking': '1',
        'currency_symbol': '',
        'cost_base': '',
        'rate_provisional': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000004',
    ),
    EntityRecord(
      id: '15863b3e-0000-4000-8000-000000000003',
      values: {
        'supplier': '9c2cec53-0000-4000-8000-000000000004',
        'days': '3',
        'lot': '1000',
        'cost': '12',
        'asking': '',
        'currency_symbol': '',
        'cost_base': '',
        'rate_provisional': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000005',
    ),
  ],
  'itemtaskcost': [
    EntityRecord(
      id: '4041f1e2-0000-4000-8000-000000000001',
      values: {
        'taskres': 'c6bd3dda-0000-4000-8000-000000000001',
        'cost': '1200',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000004',
    ),
    EntityRecord(
      id: '4041f1e2-0000-4000-8000-000000000002',
      values: {
        'taskres': 'c6bd3dda-0000-4000-8000-000000000002',
        'cost': '1500',
        'remarks': '',
      },
      parentId: '9f3833e6-0000-4000-8000-000000000004',
    ),
  ],
  'itemonhand': [
    EntityRecord(
      id: '8fee4116-0000-4000-8000-000000000001',
      values: {
        'item': '9f3833e6-0000-4000-8000-000000000001',
        'on_hand_quantity': '120',
        'unit': 'e8b51a07-0000-4000-8000-000000000001',
        'visiter_count': '3',
      },
    ),
    EntityRecord(
      id: '8fee4116-0000-4000-8000-000000000002',
      values: {
        'item': '9f3833e6-0000-4000-8000-000000000002',
        'on_hand_quantity': '40',
        'unit': 'e8b51a07-0000-4000-8000-000000000001',
        'visiter_count': '1',
      },
    ),
    EntityRecord(
      id: '8fee4116-0000-4000-8000-000000000003',
      values: {
        'item': '9f3833e6-0000-4000-8000-000000000003',
        'on_hand_quantity': '0',
        'unit': 'e8b51a07-0000-4000-8000-000000000001',
        'visiter_count': '0',
      },
    ),
  ],
  // --- 手書きの実体(tools/entity_gen/gen.js は、この行より下を上書きしない) ---
};
