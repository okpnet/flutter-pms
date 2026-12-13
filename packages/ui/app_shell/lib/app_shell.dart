/// アプリ全体の枠(メインフレーム)の部品。
///
/// - [AppMenu] / [AppMenuGroup] / [AppMenuItem]: サイドバーとハンバーガーメニューが共有するメニューの表示用モデル
/// - [AppUser] / [UserMenuAction]: ログインユーザーの表示用モデル
/// - [AppTitleBar] / [SideBar] / [HamburgerMenu] / [UserContainer]: 部品
/// - [ActionButtons]: 主・副の操作を、同じ幅で中央に横並びにするボタンの配置
/// - [ActionButtons]: 主・副の操作を、同じ幅で中央に横並びにするボタンの配置
/// - [BusyOverlay]: 長時間の処理中に、画面全体の操作と戻る操作を無効にして「計算中」を示す覆い
/// - [ScreenScaffold] / [ScreenTitle]: 機能の画面の骨組みと見出し(AppBar を使わない)
/// - [LedgerFrame]: 台帳の定型の外枠(カード・見出し行・件数・区切り線・表)
/// - [MultiMainFrame] / [SingleMainFrame] / [SelectionFrame]: フレーム(画面の枠)
///
/// 機能・認証の実体は知らない。表示する項目、権限の判定、ユーザー情報は、呼び出し側(アプリ)が渡す。
library;

export 'src/action_buttons.dart';
export 'src/app_shell_labels.dart';
export 'src/breadcrumbs.dart';
export 'src/content_width.dart';
export 'src/busy_overlay.dart';
export 'src/confirm_dialog.dart';
export 'src/hamburger_menu.dart';
export 'src/ledger_frame.dart';
export 'src/main_frame.dart';
export 'src/menu_model.dart';
export 'src/screen_scaffold.dart';
export 'src/screen_trail.dart';
export 'src/side_bar.dart';
export 'src/status_card.dart';
export 'src/title_bar.dart';
export 'src/user_container.dart';
