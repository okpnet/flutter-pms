/// AppCore のパス。文字列はこのファイルだけに書く。
abstract final class AppCorePaths {
  static const boot = '/boot';
  static const dashboard = '/dashboard';
  static const settings = '/settings';
  static const error = '/error';

  /// 権限の無いページを開こうとしたときの画面。
  static const accessDenied = '/access-denied';

  /// 開き先がまだ無い画面の案内(廃止予定・検討中・提案中)。開こうとした画面の名前は `?name=` で渡す。
  static const unavailable = '/unavailable';

  static String unavailableWith(String? name) => name == null || name.isEmpty
      ? unavailable
      : Uri(path: unavailable, queryParameters: {'name': name}).toString();

  /// エラー画面。内容があるときは `?message=` で渡す。
  static String errorWith(String? message) => message == null || message.isEmpty
      ? error
      : Uri(path: error, queryParameters: {'message': message}).toString();
}
