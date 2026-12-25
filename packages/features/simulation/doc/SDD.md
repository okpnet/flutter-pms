# simulation ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

simulation: 生産シミュレーション(納期の調整・MRP の事前検証)。計算は factory_sim(決定的)、画面は MVVM(screen_mvvm)。

- 層: features(1 機能 = 1 パッケージの画面・ルート・ハンドラ)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/features/simulation` |
| Dart ファイル(生成物を除く) | 7 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | あり |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `ISimulationGateway` | インターフェイス | 条件の取得元と MRP の事前検証の窓口。画面は、この型だけを知る。 | `lib/src/simulation_gateway.dart` |
| `CustomerOption` | クラス | 顧客の選択肢(コードと名称)。 | `lib/src/simulation_gateway.dart` |
| `QuotationRow` | クラス | 見積の一覧の 1 行。 | `lib/src/simulation_gateway.dart` |
| `SavedRun` | クラス | 保存した 1 回のシミュレーション(一覧の 1 行)。 | `lib/src/simulation_gateway.dart` |
| `simulationCanManageProvider` | Riverpod プロバイダ | 設定を書き換えられるか(管理者だけ。アプリが差し込む。既定は false)。 | `lib/src/simulation_gateway.dart` |
| `simulationGatewayProvider` | Riverpod プロバイダ | 取得元の差し込み口。アプリが上書きする(既定は未設定で、使うと例外)。 | `lib/src/simulation_gateway.dart` |
| `GraphqlSimulationGateway` | クラス | GraphQL 版(`simulation_model`)。MRP の事前検証は待ち時間が長くなるため、時間の上限を長くする。 | `lib/src/simulation_gateway.dart` |
| `SampleSimulationGateway` | クラス | メモリ上の見本(サーバーに接続しない確認用)。 | `lib/src/simulation_gateway.dart` |
| `demoSimulationSnapshot` | 関数 | 画面の確認用の見本の条件(今日から始まる。設備 2 台・品目 3 つ・受注 4 件。サーバーに接続しない)。 | `lib/src/simulation_gateway.dart` |
| `demoSimulationCustomers` | 定数・その他 |  | `lib/src/simulation_gateway.dart` |
| `SimulationModule` | クラス | アプリの枠への接続([ScreenFeatureModule])。取得元は [simulationGatewayProvider] で、アプリが差し込む。 | `lib/src/simulation_module.dart` |
| `simulationFeature` | 定数・その他 |  | `lib/src/simulation_module.dart` |
| `CandidateInput` | クラス | 候補の注文の入力 1 件。 | `lib/src/simulation_view_model.dart` |
| `MrpPreviewSummary` | クラス | MRP の事前検証の要約(件数だけ。表示の文字は画面)。 | `lib/src/simulation_view_model.dart` |
| `SimulationInputError` | 列挙型 | 入力の不備(画面が固定ラベル `sim.error.<名前>` にする)。 | `lib/src/simulation_view_model.dart` |
| `SimulationInputException` | クラス |  | `lib/src/simulation_view_model.dart` |
| `SimulationViewModel` | クラス | 生産シミュレーションの ViewModel。条件は DB から 1 回読み、候補・設定を変えての再計算は | `lib/src/simulation_view_model.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `GraphqlSimulationGateway` | Adapter(生成されたモデルと、画面の [ISimulationGateway] を変換する) | `lib/src/simulation_gateway.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `simulation_model`、`feature_shared`、`app_shell`、`screen_mvvm`、`pms_graphql`、`graph_provider`、`factory_sim`、`localized_values`
- 利用元: `pms_app`(アプリ)
- 外部パッケージ: `flutter_riverpod`、`graphql`

## 6. 設計上の決定(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 条件は DB から 1 回だけ読み(`simulation_snapshot`)、候補・設定を変えての再計算は、読み込んだ条件の上で行う(通信しない。同じ入力は同じ結果)。条件を新しくするのは「条件を読み込む」。
- **未実施**: DB の `info_access_path` への `/simulation` の登録(管理者以外がメニューで開くのに要る)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/simulation_test.dart`(12)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
