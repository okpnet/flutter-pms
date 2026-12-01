/// 帳票の出力の契約(遷移先)。他の機能・アプリはこちらだけを読み込む。実装(画面・Provider)は `report.dart` 側。
library;

import 'package:feature_shared/feature_shared.dart' show ScreenFeatureDestination;

/// 帳票の出力の画面へ。
const ScreenFeatureDestination reportDestination = ScreenFeatureDestination(
  'report',
);

/// 帳票の出力の画面のパス(アクセスパス)。
const String reportAccessPath = '/report';
