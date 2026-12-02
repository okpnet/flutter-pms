import 'package:baton_lib/baton_lib.dart';
import 'package:flutter/painting.dart' show ImageProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// トップメニューの1項目。機能が提供し、アプリが集めてサイドバー・ハンバーガーメニューにする。
///
/// 同じ [groupId] の項目は1つのグループにまとまる(複数の機能が同じグループに項目を出せる。
/// 例: 配送区分は「営業」と「購買」の両方のグループから開く)。
class MenuEntry {
  const MenuEntry({
    required this.groupId,
    required this.groupLabel,
    required this.label,
    required this.destination,
  });

  /// グループの識別子(並び順・アイコンはアプリが決める)。
  final String groupId;

  /// グループの表示名(言語ごと)。
  final String groupLabel;

  /// 項目の表示名(言語ごと)。
  final String label;

  /// 選んだときの遷移先。
  final PageDestination<Object?> destination;

  Map<String, Object?> toJson() => {
    'groupId': groupId,
    'groupLabel': groupLabel,
    'label': label,
    'destination': destination.toJson(),
  };
}

/// [inner] を、積み重ねずに枠の中の画面として開く遷移先(メニューの項目用)。
///
/// 通常の遷移は画面を積む(戻れる)が、メニューの項目は枠の中の画面を入れ替える。
/// どちらも CommandBus を通る(ログ・権限などの Middleware が掛かる)。
final class TopLevelDestination extends PageDestination<Object?> {
  const TopLevelDestination(this.inner);

  final PageDestination<Object?> inner;

  @override
  Map<String, Object?> toJson() => {...super.toJson(), 'inner': inner.toJson()};
}

/// [destination] の [TopLevelDestination] の包みを(二重でも)すべて外す。
///
/// メニューの項目が最初から包まれていても(帳票・バーコード)、枠がさらに包むため、一度だけ外すと
/// 包みが残ってパスを求められなくなる。包みを外す箇所は、必ずこの関数を使う。
PageDestination<Object?> unwrapTopLevel(PageDestination<Object?> destination) {
  var current = destination;
  while (true) {
    final Object target = current;
    if (target is! TopLevelDestination) return current;
    current = target.inner;
  }
}

/// 包まれていなければ [TopLevelDestination] で包む(すでに包まれていれば、そのまま返す)。
PageDestination<Object?> asTopLevel(PageDestination<Object?> destination) {
  final Object target = destination;
  return target is TopLevelDestination
      ? destination
      : TopLevelDestination(destination);
}

/// トップメニューの項目を提供する機能。[FeatureModule] と合わせて実装する(任意)。
///
/// 表示名は言語ごとなので、[ref] から文字列の Provider を読んで返す。
abstract interface class MenuContributor {
  List<MenuEntry> menuEntries(WidgetRef ref);
}

/// ログインユーザーの表示用の情報。実体は AppCore(ログイン・設定)が提供し、
/// アプリの枠(タイトルバー・サイドバー)が表示する。
class UserSummary {
  const UserSummary({required this.name, this.role = ''});

  final String name;
  final String role;
}

/// ログインの直後に、表示用のユーザー情報を作るための入力。
class UserSummaryRequest {
  const UserSummaryRequest({
    required this.staffId,
    required this.username,
    this.name = '',
  });

  /// アプリの DB の担当者の ID。
  final String staffId;

  /// ログインに使ったユーザーID。
  final String username;

  /// 認証サーバーの氏名。空のときがある。
  final String name;
}

/// 表示用のユーザー情報(名前と所属など)を作る関数。ログインの直後に呼ばれる。
///
/// 既定は、氏名(無ければユーザーID)だけ。アプリが [userSummaryResolverProvider] を差し替えて、
/// 担当者のモデルから氏名・所属(部署)を引く。失敗したときは、ログインを止めず、既定の表示にする。
typedef UserSummaryResolver =
    Future<UserSummary> Function(UserSummaryRequest request);

final userSummaryResolverProvider = Provider<UserSummaryResolver>(
  (ref) =>
      (request) async => UserSummary(
        name: request.name.isNotEmpty ? request.name : request.username,
      ),
);

/// ログインユーザーの顔写真。設定画面の大きなユーザーパネルが使う。既定は写真なし(名前の頭文字)。
/// 実体はアプリが差し込む(`user_profile` の顔写真)。
final userPhotoProvider = Provider<ImageProvider?>((ref) => null);

/// ログインユーザーの表示用の情報。標準値([standard])から始まり、設定画面で変更できる。
/// ログアウトすると null(メニューもユーザーも出さない)。
///
/// 標準値はアプリが差し込む(認証を導入するまでは固定の利用者)。変更は保存しない(起動のたびに標準値へ戻る)。
final userSummaryProvider = NotifierProvider<UserSummaryNotifier, UserSummary?>(
  UserSummaryNotifier.new,
);

class UserSummaryNotifier extends Notifier<UserSummary?> {
  UserSummaryNotifier([this.standard]);

  /// 標準値(起動時と [reset] のときの値)。
  final UserSummary? standard;

  @override
  UserSummary? build() => standard;

  /// 設定値を与える。
  void set(UserSummary user) => state = user;

  /// 標準値へ戻す。
  void reset() => state = standard;

  /// ログアウト(ユーザーなし)にする。
  void logout() => state = null;
}

/// 品質・文書・監査・異常の処置をまとめるメニューのグループの識別子(機能は分かれていても、メニューでは 1 つにまとまる)。
const operationsMenuGroupId = 'operations';

/// [operationsMenuGroupId] の表示名(言語ごと。基準言語は日本語)。
String operationsMenuGroupLabel(String languageCode) =>
    languageCode == 'en' ? 'Operations & improvement' : '運用と改善';

/// システムメニュー(管理者だけ)に出す項目のグループの識別子。サイドバーには出さず、管理者のユーザーメニューの
/// 「システムメニュー」から開く(承認スタンプと PDF の設定・文書階層・レポートなど、管理者の設定の入口)。
const systemMenuGroupId = 'system_menu';

/// [systemMenuGroupId] の表示名(言語ごと。基準言語は日本語)。
String systemMenuGroupLabel(String languageCode) => languageCode == 'en' ? 'System menu' : 'システムメニュー';
