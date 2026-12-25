# screen_mvvm ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

screen_mvvm: 画面(View)と機能(ViewModel)を分け、テーマからデザインを適用し、固定ラベルを注入して多言語にする MVVM の基盤。

画面(View)と機能(ViewModel)を分け、テーマからデザインを適用し、固定ラベルを注入して多言語にする MVVM の基盤。`pms_app_example`(と `pms_app`)へ機能を足すときの、画面の作り方の土台。ルートの `CLAUDE.md` の規則を適用する。 利用者: `tools/report_designer`(帳票作成アプリ)・`packages/features/report`(帳票の出力。アプリに組み込んだ最初の機能)。

### 1.2 範囲

- 場所: `packages/ui/screen_mvvm`(ui(UI 基盤))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`feature_shared`(パッケージ)、`report`(パッケージ)、`simulation`(パッケージ)、`report_designer`(パッケージ)

### 2.2 依存先(ワークスペース内)

`theme_lib`、`localized_values`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `ScreenPanel` | クラス | 見出しつきの枠(テーマの余白・角丸・色)。見出しは固定ラベルのキーまたは文字。 |
| FR-02 | `ActionButton` | クラス | [ViewAction] に結び付けたボタン。実行できないとき・実行中は押せない(固定ラベルのキーで文字を出す)。 |
| FR-03 | `ScreenDesign` | クラス | 画面のデザイン(余白・角丸・色・文字)。テーマ([ThemeData] と `theme_lib` の拡張)から作る値オブジェクト。 |
| FR-04 | `ScreenFeature` | クラス | MVVM で作った機能(画面 + ViewModel + その固定ラベル)の宣言。アプリの枠(ルーター・メニュー)に載せる単位。 |
| FR-05 | `ScreenFeatureRegistry` | クラス | [ScreenFeature] の登録簿。同じ識別子・同じパスは登録できない(後から入れ替えず、すぐに気づく)。 |
| FR-06 | `LabelScope` | クラス | 固定ラベルの一覧([LabelCatalog])と言語を、下の画面へ渡す(注入する)。 |
| FR-07 | `LabelText` | クラス | 固定ラベルの文字(キーで引く)。 |
| FR-08 | `ViewModelScope` | クラス | ViewModel を作って(または受け取って)、下の画面へ渡す。作ったものは、画面が無くなるときに破棄する。 |
| FR-09 | `ScreenView` | 抽象クラス | 画面(View)の基底。ViewModel とデザインを受け取って組み立てるだけで、状態・処理は持たない。 |
| FR-10 | `ScreenBinder` | クラス | ViewModel を作り、関数で書いた画面に結び付ける(クラスを作るほどでない画面用)。 |
| FR-11 | `ViewModel` | 抽象クラス | 画面の状態と操作を持つ ViewModel の基底(MVVM の VM)。画面(View)の部品を知らない。 |
| FR-12 | `ViewAction` | クラス | ViewModel の操作(ボタンなどに結び付ける)。実行できるか・実行中かを持つ。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: **分離**: ViewModel は画面の部品(`Widget`・`BuildContext`)を知らない。View は状態・処理を持たず、ViewModel と `ScreenDesign` を受け取って組み立てるだけ。通知は `ChangeNotifier`(破棄後の通知は無視)。Riverpod には依存しない(使うアプリは、`ViewModel` …
- **使い方の要点**: class CounterViewModel extends ViewModel {

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/screen_mvvm.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 6 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 6 件。

- `test/screen_mvvm_test.dart`
  - ViewModel を作って View に渡し、操作で View が作り直される。条件を満たさないと押せない
  - 固定ラベルは注入した一覧と言語で変わる。スコープが無いときはキー
  - デザインはテーマから決まる(SpaceField の余白)
  - runBusy: 失敗は例外にせず error に入れる。処理中は isBusy。破棄後は通知しない
  - ViewAction: 失敗は lastError に入り、実行中は重ねて実行しない
  - ScreenFeatureRegistry: 重複は登録できない。ラベルは機能をまたいで合成する

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
