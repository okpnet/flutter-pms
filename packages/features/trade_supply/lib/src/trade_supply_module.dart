import 'package:entity_operation/entity_operation.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:feature_shared/feature_shared.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'entities/trade_supply_definitions.dart';
import 'entities/trade_supply_labels.dart';
import 'i18n/strings_provider.dart';

/// 支給をアプリへ組み込むための口。
///
/// 支給は、受注明細(顧客からの支給予定)・発注明細(発注先への支給予定)の台帳の行の操作として出す。
/// 操作は、この機能がアプリに入っているときだけ、相手の台帳に足される([rowActionContributions])。
/// 受注・発注の機能は、この機能を知らない(アプリに入れる・外すで、支給の機能を有効・無効にできる)。
/// 取得元はサンプル(メモリ上)で、GraphQL 版は `tradeSupplyRepositories` を差し替える。
class TradeSupplyModule extends EntityFeatureModule {
  const TradeSupplyModule();

  @override
  List<EntityDefinition> get definitions => tradeSupplyDefinitions;

  @override
  String get menuGroupId => 'trade_supply';

  @override
  String menuGroupLabel(WidgetRef ref) =>
      TradeSupplyLabels(ref.watch(tradeSupplyStringsProvider)).menuGroup;

  @override
  EntityLabels labelsOf(WidgetRef ref) =>
      TradeSupplyLabels(ref.watch(tradeSupplyStringsProvider));

  @override
  Map<String, List<RowAction>> get rowActionContributions => {
    for (final side in TradeSide.values)
      side.detailEntityKey: [
        side.rowAction(
          operation: 'supply',
          actionKey: 'do_${side.keyInfix}_supply',
          whenNone: const ['cancel_closed'],
          labels: _actionLabels(side),
        ),
        // 顧客支給の受入・検品(受注側だけ)
        if (side == TradeSide.order)
          side.rowAction(
            operation: 'supplyreceive',
            actionKey: 'do_order_supplyreceive',
            whenNone: const ['cancel_closed'],
            labels: const {
              'ja': '支給の受入・検品',
              'en': 'Receive supplied material',
            },
          ),
        // 2 段階(仮止めで受け入れ → あとで検品)
        if (side == TradeSide.order) ...[
          side.rowAction(
            operation: 'supplyhold',
            actionKey: 'do_order_supplyhold',
            whenNone: const ['cancel_closed'],
            labels: const {
              'ja': '支給の受入(検品の前)',
              'en': 'Receive supplied material (before inspection)',
            },
          ),
          side.rowAction(
            operation: 'supplyinspect',
            actionKey: 'do_order_supplyinspect',
            labels: const {
              'ja': '支給の検品',
              'en': 'Inspect supplied material',
            },
          ),
        ],
      ],
  };

  /// 操作の名称(言語コード → 名称)。
  static Map<String, String> _actionLabels(TradeSide side) => switch (side) {
    TradeSide.order => const {'ja': '支給予定', 'en': 'Supply plan'},
    TradeSide.purchase => const {'ja': '支給(発注先へ)', 'en': 'Supply to supplier'},
  };
}
