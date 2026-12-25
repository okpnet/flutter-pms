import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/trade_shipping_definitions.dart';
import 'entities/trade_shipping_labels.dart';
import 'i18n/strings_provider.dart';

/// 出荷実績をアプリへ組み込むための口。
///
/// 出荷オーダー明細(出荷予定の子の台帳)の行の操作「出荷実績を登録」として出す。
/// 操作は、この機能がアプリに入っているときだけ、相手の台帳に足される([rowActionContributions])。
/// 出荷予定の機能(`sales`)は、この機能を知らない。
class TradeShippingModule extends EntityFeatureModule {
  const TradeShippingModule();

  @override
  List<EntityDefinition> get definitions => tradeShippingDefinitions;

  @override
  String get menuGroupId => 'trade_shipping';

  @override
  String menuGroupLabel(WidgetRef ref) =>
      TradeShippingLabels(ref.watch(tradeShippingStringsProvider)).menuGroup;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      TradeShippingLabels(ref.watch(tradeShippingStringsProvider));

  @override
  Map<String, List<RowAction>> get rowActionContributions => {
    shipLineKey: [
      const RowAction(
        key: 'do_ship_record',
        target: shipRecordKey,
        // 出荷オーダー明細の id と、予定の数量(出荷数量の初期値)
        initialValues: {'target': RowAction.idSource, 'quantity': 'qty'},
        labels: {'ja': '出荷実績を登録', 'en': 'Register shipment'},
      ),
    ],
  };
}
