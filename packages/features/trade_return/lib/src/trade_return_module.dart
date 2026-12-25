import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/trade_return_definitions.dart';
import 'entities/trade_return_labels.dart';
import 'i18n/strings_provider.dart';

/// 返品をアプリへ組み込むための口。
///
/// 返品は、受注明細(顧客からの返品)・発注明細(仕入先・外注先への返品)の台帳の行の操作として出す。
/// 操作は、この機能がアプリに入っているときだけ、相手の台帳に足される([rowActionContributions])。
/// 受注・発注の機能は、この機能を知らない(アプリに入れる・外すで、返品の機能を有効・無効にできる)。
/// 取得元はサンプル(メモリ上)で、GraphQL 版は `tradeReturnRepositories` を差し替える。
class TradeReturnModule extends EntityFeatureModule {
  const TradeReturnModule();

  @override
  List<EntityDefinition> get definitions => tradeReturnDefinitions;

  @override
  String get menuGroupId => 'trade_return';

  @override
  String menuGroupLabel(WidgetRef ref) =>
      TradeReturnLabels(ref.watch(tradeReturnStringsProvider)).menuGroup;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      TradeReturnLabels(ref.watch(tradeReturnStringsProvider));

  @override
  Map<String, List<RowAction>> get rowActionContributions => {
    for (final side in TradeSide.values)
      side.detailEntityKey: [
        side.rowAction(
          operation: 'return',
          actionKey: 'do_${side.keyInfix}_return',
          whenNone: const ['cancel_closed'],
          labels: _actionLabels(side),
        ),
      ],
  };

  /// 操作の名称(言語コード → 名称)。
  static Map<String, String> _actionLabels(TradeSide side) => switch (side) {
    TradeSide.order => const {'ja': '返品', 'en': 'Return'},
    TradeSide.purchase => const {'ja': '仕入先へ返品', 'en': 'Return to supplier'},
  };
}
