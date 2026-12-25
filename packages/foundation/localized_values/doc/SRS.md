# localized_values ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

localized_values: 言語別の値(呼称・文章・ラベル)の表示の代替と、保存で送る差分。純 Dart。

### 1.2 範囲

- 場所: `packages/foundation/localized_values`(foundation(画面を持たない汎用部品))
- 種類: 純 Dart パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`report_designer_app`(ツール)、`feature_shared`(パッケージ)、`cost`(パッケージ)、`item`(パッケージ)、`organization`(パッケージ)、`plan_change`(パッケージ)、`production_process`(パッケージ)、`quality`(パッケージ)、`quality_document`(パッケージ)、`report`(パッケージ)、`resource`(パッケージ)、`shared_master`(パッケージ)、`simulation`(パッケージ)、`system`(パッケージ)、`report_template`(パッケージ)、`report_designer`(パッケージ)、`screen_mvvm`(パッケージ)

### 2.2 依存先(ワークスペース内)

なし

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `LabelCatalog` | クラス | 固定のラベル(画面・帳票の項目名など)の一覧。キー → 言語別の値([LocalizedValues])。 |
| FR-02 | `LocalizedValues` | クラス | 言語コード → 値 の言語別の値。値オブジェクト(Value Object)。 |
| FR-03 | `LocalizedValuesChange` | クラス | 保存で送る、変わった言語だけの値。 |

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/localized_values.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 29 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 2 件、テストケース 29 件。

- `test/label_catalog_test.dart`
  - 言語 → 地域なし → 基準の言語の順で引く。キーが無いときはキー
  - {名前} は args で置き換える。{{ は {
  - 翻訳の漏れ・追加・消去・名前の変更・注入(merge)
  - JSON の往復。形の違う項目は読み飛ばす
- `test/localized_values_test.dart`
  - 指定の言語があればそれを使う
  - 指定の言語が無ければ ja に代替する
  - 空文字・空白だけは未入力として代替する
  - ja が無ければ入っている言語の先頭(渡された順)に代替する
  - ja が先に無くても、他の言語だけで表示できる
  - 代替の言語を変えられる
  - どれも未入力なら空文字
  - 言語コードは大文字小文字を区別しない
  - exact は代替しない
  - toJson
  - 言語を絞った問い合わせ(言語のコードなし)は、絞った言語の値になる
  - queriedLanguage を変えられる
  - 言語のコードがあれば、言語ごとの値になり、代替できる
  - 辞書が無い・値が無いときは空
  - 同じ言語が複数あれば、先のものを使う
  - 変わらなければ空
  - 変わった言語だけを送る(他の言語は送らない)
  - EN の利用者が ja の無い行を読んで ja を触らずに en だけ変える
  - 元が未入力で、編集後も未入力なら送らない
  - 値を消すと空文字を送る
  - 編集後に無くなった言語は、空文字で消す
  - 新規は、入力した言語だけを送る
  - 全部を空にすると、値が残らない(名称は APL02 になる)
  - ja を消しても en があれば残る
  - 新規で値が無い

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
