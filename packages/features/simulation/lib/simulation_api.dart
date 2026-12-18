/// 生産シミュレーションの契約(遷移先)。他の機能・アプリはこちらだけを読み込む。
library;

import 'package:feature_shared/feature_shared.dart' show ScreenFeatureDestination;

/// 生産シミュレーションの画面へ。
const ScreenFeatureDestination simulationDestination = ScreenFeatureDestination('simulation');

/// 画面のパス(アクセスパス)。
const String simulationAccessPath = '/simulation';
