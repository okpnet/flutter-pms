# screen_mvvm ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

screen_mvvm: 画面(View)と機能(ViewModel)を分け、テーマからデザインを適用し、固定ラベルを注入して多言語にする MVVM の基盤。

- 層: ui(UI 基盤)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/ui/screen_mvvm` |
| Dart ファイル(生成物を除く) | 7 |
| `lib/src` の分け方 | `design(2)`、`feature(1)`、`labels(1)`、`view(1)`、`view_model(1)` |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `ScreenPanel` | クラス | 見出しつきの枠(テーマの余白・角丸・色)。見出しは固定ラベルのキーまたは文字。 | `lib/src/design/designed_widgets.dart` |
| `ActionButton` | クラス | [ViewAction] に結び付けたボタン。実行できないとき・実行中は押せない(固定ラベルのキーで文字を出す)。 | `lib/src/design/designed_widgets.dart` |
| `ScreenDesign` | クラス | 画面のデザイン(余白・角丸・色・文字)。テーマ([ThemeData] と `theme_lib` の拡張)から作る値オブジェクト。 | `lib/src/design/screen_design.dart` |
| `ScreenFeature` | クラス | MVVM で作った機能(画面 + ViewModel + その固定ラベル)の宣言。アプリの枠(ルーター・メニュー)に載せる単位。 | `lib/src/feature/screen_feature.dart` |
| `ScreenFeatureRegistry` | クラス | [ScreenFeature] の登録簿。同じ識別子・同じパスは登録できない(後から入れ替えず、すぐに気づく)。 | `lib/src/feature/screen_feature.dart` |
| `LabelScope` | クラス | 固定ラベルの一覧([LabelCatalog])と言語を、下の画面へ渡す(注入する)。 | `lib/src/labels/label_scope.dart` |
| `LabelText` | クラス | 固定ラベルの文字(キーで引く)。 | `lib/src/labels/label_scope.dart` |
| `ViewModelScope` | クラス | ViewModel を作って(または受け取って)、下の画面へ渡す。作ったものは、画面が無くなるときに破棄する。 | `lib/src/view/view_model_scope.dart` |
| `ScreenView` | 抽象クラス | 画面(View)の基底。ViewModel とデザインを受け取って組み立てるだけで、状態・処理は持たない。 | `lib/src/view/view_model_scope.dart` |
| `ScreenBinder` | クラス | ViewModel を作り、関数で書いた画面に結び付ける(クラスを作るほどでない画面用)。 | `lib/src/view/view_model_scope.dart` |
| `ViewModel` | 抽象クラス | 画面の状態と操作を持つ ViewModel の基底(MVVM の VM)。画面(View)の部品を知らない。 | `lib/src/view_model/view_model.dart` |
| `ViewAction` | クラス | ViewModel の操作(ボタンなどに結び付ける)。実行できるか・実行中かを持つ。 | `lib/src/view_model/view_model.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `ScreenFeature` | Strategy(画面の作り方を値として渡す)/ Registry。 | `lib/src/feature/screen_feature.dart` |
| `ViewModelScope` | Dependency Injection(ViewModel を外から渡す)/ Service Locator ではなく、木の上から渡す。 | `lib/src/view/view_model_scope.dart` |
| `ViewModel` | Observer(ChangeNotifier)/ Template Method([runBusy])。 | `lib/src/view_model/view_model.dart` |
| `ViewAction` | Command(操作をオブジェクトにする)。 | `lib/src/view_model/view_model.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `theme_lib`、`localized_values`
- 利用元: `feature_shared`(パッケージ)、`report`(パッケージ)、`simulation`(パッケージ)、`report_designer`(パッケージ)
- 外部パッケージ: なし

## 6. 設計上の決定(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: **分離**: ViewModel は画面の部品(`Widget`・`BuildContext`)を知らない。View は状態・処理を持たず、ViewModel と `ScreenDesign` を受け取って組み立てるだけ。通知は `ChangeNotifier`(破棄後の通知は無視)。Riverpod には依存しない(使うアプリは、`ViewModel` …
- **使い方の要点**: class CounterViewModel extends ViewModel {

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/screen_mvvm_test.dart`(6)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
