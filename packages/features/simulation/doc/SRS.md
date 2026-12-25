# simulation ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

simulation: 生産シミュレーション(納期の調整・MRP の事前検証)。計算は factory_sim(決定的)、画面は MVVM(screen_mvvm)。

生産シミュレーション(納期の調整・MRP の事前検証)。ルートの `CLAUDE.md` の規則を適用する。計算は `packages/foundation/factory_sim`(決定的。方針は `issue/202612.md#20261218_0002`)、画面は MVVM(`screen_mvvm`)。メニューは「生産」、パスは `/simulation`。

### 1.2 範囲

- 場所: `packages/features/simulation`(features(1 機能 = 1 パッケージの画面・ルート・ハンドラ))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`pms_app`(アプリ)

### 2.2 依存先(ワークスペース内)

`simulation_model`、`feature_shared`、`app_shell`、`screen_mvvm`、`pms_graphql`、`graph_provider`、`factory_sim`、`localized_values`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `ISimulationGateway` | インターフェイス | 条件の取得元と MRP の事前検証の窓口。画面は、この型だけを知る。 |
| FR-02 | `CustomerOption` | クラス | 顧客の選択肢(コードと名称)。 |
| FR-03 | `QuotationRow` | クラス | 見積の一覧の 1 行。 |
| FR-04 | `SavedRun` | クラス | 保存した 1 回のシミュレーション(一覧の 1 行)。 |
| FR-05 | `simulationCanManageProvider` | Riverpod プロバイダ | 設定を書き換えられるか(管理者だけ。アプリが差し込む。既定は false)。 |
| FR-06 | `simulationGatewayProvider` | Riverpod プロバイダ | 取得元の差し込み口。アプリが上書きする(既定は未設定で、使うと例外)。 |
| FR-07 | `GraphqlSimulationGateway` | クラス | GraphQL 版(`simulation_model`)。MRP の事前検証は待ち時間が長くなるため、時間の上限を長くする。 |
| FR-08 | `SampleSimulationGateway` | クラス | メモリ上の見本(サーバーに接続しない確認用)。 |
| FR-09 | `demoSimulationSnapshot` | 関数 | 画面の確認用の見本の条件(今日から始まる。設備 2 台・品目 3 つ・受注 4 件。サーバーに接続しない)。 |
| FR-10 | `demoSimulationCustomers` | 定数・その他 |  |
| FR-11 | `SimulationModule` | クラス | アプリの枠への接続([ScreenFeatureModule])。取得元は [simulationGatewayProvider] で、アプリが差し込む。 |
| FR-12 | `simulationFeature` | 定数・その他 |  |
| FR-13 | `CandidateInput` | クラス | 候補の注文の入力 1 件。 |
| FR-14 | `MrpPreviewSummary` | クラス | MRP の事前検証の要約(件数だけ。表示の文字は画面)。 |
| FR-15 | `SimulationInputError` | 列挙型 | 入力の不備(画面が固定ラベル `sim.error.<名前>` にする)。 |
| FR-16 | `SimulationInputException` | クラス |  |
| FR-17 | `SimulationViewModel` | クラス | 生産シミュレーションの ViewModel。条件は DB から 1 回読み、候補・設定を変えての再計算は |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 条件は DB から 1 回だけ読み(`simulation_snapshot`)、候補・設定を変えての再計算は、読み込んだ条件の上で行う(通信しない。同じ入力は同じ結果)。条件を新しくするのは「条件を読み込む」。
- **未実施**: DB の `info_access_path` への `/simulation` の登録(管理者以外がメニューで開くのに要る)。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/simulation.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 12 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 12 件。

- `test/simulation_test.dart`
  - 条件を読み込むと、候補なしの結果が出る
  - 特急の候補を入れると、既存の受注の余裕が減る
  - 設定の入力(移動時間)が結果に反映される
  - 数量が 0 以下なら、入力の不備として止める
  - MRP の事前検証: 顧客・納期が無ければ止め、あれば件数を出す
  - 結果を保存すると、履歴に出る(追記のみ)
  - 見積: 候補から登録し、受注にできる。顧客が無い・混在は止める
  - 見積: 明細の表示・失注の印・改訂(改訂元つきの新しい見積)
  - 設定の編集: 保存すると、計算に反映される。他の節は残る。不正な値は止める
  - 設定の編集: 管理者でなければ保存できない
  - 顧客の名称: 名称があれば「コード 名称」、無ければコード(ID の先頭)で出す
  - 画面: 結果の表・負荷のグラフ・前提が出る

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
