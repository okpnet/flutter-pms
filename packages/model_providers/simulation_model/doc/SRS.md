# simulation_model ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

simulation_model: 「シミュレーション(納期の調整・MRP の検証・見積)」機能の GraphQL モデル(gql/*.yaml から生成。手で編集しない)。

### 1.2 範囲

- 場所: `packages/model_providers/simulation_model`(model_providers(機能ごとの GraphQL モデル))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`simulation`(パッケージ)

### 2.2 依存先(ワークスペース内)

`pms_graphql`

テスト用: `data_test_harness`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、画面ごとの GraphQL の読み込み・登録・更新・関数の呼び出しを、次のとおり提供する(`gql/*.yaml` が定義。型は生成する)。

| ID | 名前 | 種類 | 対象 | 要求 |
|---|---|---|---|---|
| FR-01 | `QuotationRegisterPageCall` | DB 関数の呼び出し | `quotationRegister` | errcode: OPR00 顧客・担当者が無い / OPR01 改訂元・品目が無い / OPR02 明細が不正。 |
| FR-02 | `QuotationToOrderPageCall` | DB 関数の呼び出し | `quotationToOrder` | errcode: OPR00 担当者が無い / OPR01 見積・明細が無い / OPR02 単価の無い明細 / OPR03 すでに受注・失注・承認が済んでいない。 |
| FR-03 | `QuotationPage` | 読み込み | `trans_quotation` | 見積の一覧(1 行 = 見積 1 件) |
| FR-04 | `QuotationDetailPage` | 読み込み | `trans_quotation_detail` | 見積明細(提出時の値。原価の目安・納期の確からしさは写した値) |
| FR-05 | `QuotationLostPageEdit` | 更新 | `trans_quotation` | 失注・取り下げの印(lost だけを更新。受注済みは DB の CHECK が止める。戻すときは false) |
| FR-06 | `SimulationSnapshotPageCall` | DB 関数の呼び出し |  | errcode: OPR02 引数が不正。 |
| FR-07 | `SimMrpPreviewPageCall` | DB 関数の呼び出し | `simMrpPreview` | errcode: OPR00 担当者・顧客が無い / OPR01 品目が無い / OPR02 引数が不正 / OPR03 MRP を実行中。全受注の事前検証は、受注の件数に比例して長くなる(クライアントの待ち時間に注意)。 |
| FR-08 | `SimSavePageCall` | DB 関数の呼び出し | `simSave` | errcode: OPR00 担当者が無い / OPR02 引数が不正。 |
| FR-09 | `SimRunPage` | 読み込み | `sim_run` | 実行(1 行 = 保存した 1 回のシミュレーション)。summary は結果の要約(JSON)。条件(snapshot)・結果(result)は大きいため、一覧には含めない(SimRunDetailPage) |
| FR-10 | `SimRunDetailPage` | 読み込み | `sim_run` | 実行の詳細(条件 snapshot と結果 result の JSON。sim_run_id で絞って 1 件読む) |
| FR-11 | `SimCandidatePage` | 読み込み | `sim_candidate` | 候補(実行に使った、登録前の候補の注文) |
| FR-12 | `SimMrpResultPage` | 読み込み | `sim_mrp_result` | MRP の事前検証の結果(実行ごとに 1 件。result は sim_mrp_preview の戻り) |
| FR-13 | `SimulationSettingsPage` | 読み込み | `info_app` | info_app は固定の 1 件。設定は JSON(version と機能ごとのキー)で、simulation の節だけを差し替えて、全体を書き戻す。 |
| FR-14 | `SimulationSettingsPageEdit` | 更新 | `info_app` | 設定の更新(settings だけ。渡した列だけが変わる)。更新者は引数。書き込みは、DB でも管理者だけ(トリガー trg_00_admin_only_column。ADM01) |
| FR-15 | `SimulationCustomerPage` | 読み込み | `mstr_stakeholder` | ---- 顧客の名称(納期の調整・見積の顧客の選択と表示)。読み取りだけ ---- |

手書きの公開面は次のとおり。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FA-01 | `QuotationDetailPageFilterSpec` | 抽象クラス |  |
| FA-02 | `QuotationPageFilterSpec` | 抽象クラス |  |
| FA-03 | `SimCandidatePageFilterSpec` | 抽象クラス |  |
| FA-04 | `SimMrpResultPageFilterSpec` | 抽象クラス |  |
| FA-05 | `SimRunDetailPageFilterSpec` | 抽象クラス |  |
| FA-06 | `SimRunPageFilterSpec` | 抽象クラス |  |
| FA-07 | `SimulationCustomerPageFilterSpec` | 抽象クラス |  |
| FA-08 | `SimulationSettingsPageFilterSpec` | 抽象クラス |  |

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/simulation_model.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 17 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 2 件、テストケース 17 件。

- `test/server_read_test.dart`
  - QuotationDetailPageRead
  - QuotationPageRead
  - SimCandidatePageRead
  - SimMrpResultPageRead
  - SimRunDetailPageRead
  - SimRunPageRead
  - 遅延が制限時間を超えるとタイムアウトで終わる
  - 応答の途中・前の切断は Err(NetworkError)
  - 認証エラー(401/403)は Err(ServerError) でステータスを持つ
  - 認証ヘッダーが要求に付く
  - 切断のあと、サーバーが戻れば次の問い合わせは成功する
- `test/simulation_call_test.dart`
  - simulationSnapshot は、条件を JSON で返す(キーが揃う)
  - simulationSnapshot は、不正な期間を OPR02 で断る
  - simMrpPreview は、空の対象を OPR02 で断る(何も実行しない)
  - simMrpPreview は、存在しない顧客の候補を OPR00 で断る
  - quotationRegister は、存在しない顧客を OPR00 で断る
  - quotationToOrder は、存在しない見積を OPR01 で断る

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
