# shared_master_model ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

shared_master_model: shared_master 機能の GraphQL モデル(gql/*.yaml から生成。手で編集しない)。

### 1.2 範囲

- 場所: `packages/model_providers/shared_master_model`(model_providers(機能ごとの GraphQL モデル))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`shared_master`(パッケージ)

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
| FR-01 | `StakeholderPage` | 読み込み |  | 利害関係者(顧客・外部供給者・運送業者をフラグで見分ける。画面は1つ) |
| FR-02 | `StakeholderContactSummaryPage` | 読み込み |  | 利害関係者の窓口(担当者)の要約(台帳の「担当者」の列。利害関係者の ID で結び付ける) |
| FR-03 | `StakeholderPageEdit` | 更新 | `mstr_stakeholder` | 配送区分(mstr_shipping_kind_id)は、配送区分の取得元が GraphQL 版になるまで書かない。住所は扱わない。 |
| FR-04 | `StakeholderPageCreate` | 登録 | `mstr_stakeholder` | 利害関係者の登録(記号 symbol は DB が採番する。コードの重複は部分一意索引 mstr_stakeholder_ix_code_active が止める) |
| FR-05 | `StakeholderAppellationSavePageCall` | DB 関数の呼び出し | `sharedAppellationSave` | 呼称(名称・読み・略称)の登録・更新(p_appellation_id が無ければ新規) |
| FR-06 | `StakeholderProvisionPage` | 読み込み | `mstr_stakeholder_provision` | 利害関係者の提供項目(ISO 9001 4項。会社が何を提供するか)。提供(info_provision)を、利害関係者に結び付ける |
| FR-07 | `StakeholderProvisionPageEdit` | 更新 | `mstr_stakeholder_provision` |  |
| FR-08 | `StakeholderProvisionPageCreate` | 登録 | `mstr_stakeholder_provision` |  |

手書きの公開面は次のとおり。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FA-01 | `StakeholderContactSummaryPageFilterSpec` | 抽象クラス |  |
| FA-02 | `StakeholderPageFilterSpec` | 抽象クラス |  |
| FA-03 | `StakeholderProvisionPageFilterSpec` | 抽象クラス |  |

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/shared_master_model.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 8 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 8 件。

- `test/server_read_test.dart`
  - StakeholderContactSummaryPageRead
  - StakeholderPageRead
  - StakeholderProvisionPageRead
  - 遅延が制限時間を超えるとタイムアウトで終わる
  - 応答の途中・前の切断は Err(NetworkError)
  - 認証エラー(401/403)は Err(ServerError) でステータスを持つ
  - 認証ヘッダーが要求に付く
  - 切断のあと、サーバーが戻れば次の問い合わせは成功する

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
