/// 返品の契約(操作の実体のキー)。他の機能・アプリはこちらだけを読み込む。
/// 実装(画面・ハンドラ)は `trade_return.dart` 側にあり、ここからは参照しない。
library;

export 'src/entities/trade_return_definitions.dart'
    show returnKindReceiveKey, returnKindSendKey, returnOperationKeyOf;
