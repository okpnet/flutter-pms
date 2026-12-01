import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:feature_shared/feature_shared.dart';

import 'report_labels.dart';
import 'report_print_view.dart';

/// 帳票の機能の宣言(MVVM。画面・ViewModel・固定ラベル)。アプリの枠への接続は [ReportModule]([ScreenFeatureModule])。
final ScreenFeature reportFeature = ScreenFeature(
  id: reportFeatureId,
  path: reportPath,
  titleKey: 'report.title',
  menuGroupId: 'report',
  menuGroupKey: 'report.group',
  labels: reportLabels(),
  builder: (context) => const ReportScreen(),
);

/// 機能の識別子。
const reportFeatureId = 'report';

/// 画面のパス(アクセスパス)。
const reportPath = '/report';

/// 帳票の出力をアプリへ組み込むための口。ルート・遷移先・メニューは [ScreenFeatureModule] が受け持つ。
///
/// 帳票の取得元・PDF の保存先・フォントは、Provider([reportSourceProvider] など)で、アプリが差し込む
/// (既定は組み込みの見本・OS のダイアログ・同梱のフォント)。
class ReportModule extends ScreenFeatureModule {
  const ReportModule();

  @override
  ScreenFeature get feature => reportFeature;
}
