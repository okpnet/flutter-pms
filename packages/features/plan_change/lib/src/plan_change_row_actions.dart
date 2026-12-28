import 'package:entity_screens/entity_screens.dart';

/// 受注明細・発注明細・生産計画の台帳の行に足す操作(キャンセル・停止・再開・納期の変更・打ち切り)。
///
/// 開く先の実体(`actordercancel` など)はこの機能が持つ。相手の機能(`sales`・`purchasing`・`production_plan`)は、
/// この機能を知らない(アプリに入れる・外すで、操作の有効・無効を決める)。出し分けは、行の状態の真偽の列
/// (`stop`・`cancel_closed`・`discontinue`)だけで決める。
const planChangeRowActionContributions = <String, List<RowAction>>{
  'orderdetail': [
    RowAction(
      key: 'do_order_cancel',
      target: 'actordercancel',
      initialValues: {
        'target': RowAction.idSource,
        'item': 'item_id',
        'quantity': 'quantity',
      },
      whenNone: ['cancel_closed'],
      labels: {'ja': 'キャンセル', 'en': 'Cancel'},
    ),
    RowAction(
      key: 'do_order_stop',
      target: 'actorderstop',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenNone: ['stop', 'cancel_closed'],
      labels: {'ja': '停止', 'en': 'Stop'},
    ),
    RowAction(
      key: 'do_order_resume',
      target: 'actorderresume',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenAny: ['stop'],
      labels: {'ja': '再開', 'en': 'Resume'},
    ),
    RowAction(
      key: 'do_order_change',
      target: 'actorderchange',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenNone: ['cancel_closed'],
      labels: {'ja': '納期の変更', 'en': 'Change due date'},
    ),
  ],
  'purdetail': [
    RowAction(
      key: 'do_purchase_cancel',
      target: 'actpurcancel',
      initialValues: {
        'target': RowAction.idSource,
        'item': 'item_id',
        'quantity': 'quantity',
      },
      whenNone: ['cancel_closed'],
      labels: {'ja': 'キャンセル', 'en': 'Cancel'},
    ),
    RowAction(
      key: 'do_purchase_stop',
      target: 'actpurstop',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenNone: ['stop', 'cancel_closed'],
      labels: {'ja': '停止', 'en': 'Stop'},
    ),
    RowAction(
      key: 'do_purchase_resume',
      target: 'actpurresume',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenAny: ['stop'],
      labels: {'ja': '再開', 'en': 'Resume'},
    ),
    RowAction(
      key: 'do_purchase_change',
      target: 'actpurchange',
      initialValues: {'target': RowAction.idSource, 'item': 'item_id'},
      whenNone: ['cancel_closed'],
      labels: {'ja': '納期の変更', 'en': 'Change due date'},
    ),
  ],
  'opsplan': [
    RowAction(
      key: 'do_plan_stop',
      target: 'actopsstop',
      initialValues: {'target': RowAction.idSource},
      whenNone: ['stop', 'discontinue'],
      labels: {'ja': '停止', 'en': 'Stop'},
    ),
    RowAction(
      key: 'do_plan_resume',
      target: 'actopsresume',
      initialValues: {'target': RowAction.idSource},
      whenAny: ['stop'],
      whenNone: ['discontinue'],
      labels: {'ja': '再開', 'en': 'Resume'},
    ),
    RowAction(
      key: 'do_plan_discontinue',
      target: 'actopsdiscontinue',
      initialValues: {'target': RowAction.idSource},
      whenNone: ['discontinue'],
      labels: {'ja': '打ち切り', 'en': 'Discontinue'},
    ),
  ],
};
