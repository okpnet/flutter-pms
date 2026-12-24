/// 支給の契約(操作の実体のキー・場面)。他の機能・アプリはこちらだけを読み込む。
/// 実装(画面・ハンドラ)は `trade_supply.dart` 側にあり、ここからは参照しない。
library;

export 'src/entities/trade_supply_definitions.dart'
    show SupplyScene, supplyOperationKeyOf;
