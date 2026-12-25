import '../../imports.dart';
import 'app_features.dart';

///アプリの枠(ShellRoute)の外に置く機能。サイドバーに項目を出さず、ルーターの枠の外へ追加する。
///メンテナンス中のページは、枠(サイドバー・タイトルバー)を持たず、ほかのページへリンクしない。
///機能の一覧と追加・削除は `app_features.dart` の 1 か所で決める。
final List<FeatureModule> standaloneFeatureModules = standaloneModulesOf(enabledAppFeatures);

///アプリに組み込む機能(ライブラリ)の一覧。並び順がサイドバーのグループの並び順になる。
///機能の一覧と追加・削除は `app_features.dart` の 1 か所で決める。
final List<FeatureModule> featureModules = framedModulesOf(enabledAppFeatures);
