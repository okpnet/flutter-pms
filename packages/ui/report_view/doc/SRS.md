# report_view ソフトウェア要求仕様(SRS)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. はじめに

### 1.1 目的

report_view: 帳票(report_template の定義)の画面表示。用紙・要素(文字・ラベル・値・四角・線・表・バーコード)を、PDF と同じ文字・位置・大きさで描く。

帳票(`report_template` の定義)の画面表示。用紙と要素(文字・ラベル・値・四角・線・表・バーコード)を、**PDF と同じ文字・位置・大きさ**で描く。ルートの `CLAUDE.md` の規則を適用する。 利用元: `tools/report_designer`(デザイナーの用紙。要素ごとに選択・ドラッグを差し込む)、`packages/features/report`(帳票のプレビュー)。

### 1.2 範囲

- 場所: `packages/ui/report_view`(ui(UI 基盤))
- 種類: Flutter パッケージ
- 参照: ワークスペースのルート `CLAUDE.md`(アーキテクチャ・規則)、`doc/SRS.md`(システム全体)、このライブラリの `doc/SDD.md`(設計)、`CLAUDE.md`(規則・仕様)。

## 2. 全体説明

### 2.1 利用元(このライブラリを使うもの)

`report`(パッケージ)、`report_designer`(パッケージ)

### 2.2 依存先(ワークスペース内)

`report_template`

依存は上から下への一方向だけ(`apps → features → core → ui / model_providers / infra → foundation`)。逆向き・同じ層どうし(features どうしなど)の依存を持たない。

### 2.3 制約

- 規則は `CLAUDE.md`(ルート・層・パッケージ)に従う。名前は Flutter の慣習、クラス名は意味が通る英語の名詞。
- 生成物(`*.g.dart`・`*.graphql.dart`・`strings*.g.dart` ほか)は手で編集しない。
- GraphQL へ通信する前に、メンテナンス中・セッション切れを確認する(アプリ側。`GraphqlAccessGuard`)。

## 3. 機能要件

このライブラリは、次の公開面(型・関数)を提供する。

| ID | 名前 | 種類 | 要求(ドキュメントコメントより) |
|---|---|---|---|
| FR-01 | `parseHexColor` | 関数 | `#RRGGBB` を色にする(読めないときは黒)。 |
| FR-02 | `ReportElementView` | クラス | 帳票の 1 つの要素の表示(幅 × 高さ = 要素の大きさ × 拡大)。 |
| FR-03 | `ReportPageView` | クラス | 帳票の 1 ページの表示(用紙 + すべての要素)。用紙の大きさは、定義の用紙 × [zoom]。 |

### 3.1 仕様の要点(`CLAUDE.md` より)

- **構成**: | 場所 | 内容 |
- **仕様**: 文字・表の行・バーコードの形は、`report_template` の `ReportResolver`・`BarcodeLayout`(PDF の出力と同じ計算)の結果を描く。画面で別に文字・形を作らない。

## 4. 非機能要件

| ID | 要求 | このライブラリでの状態 |
|---|---|---|
| NFR-01 | ログ: 実行したときの、このライブラリが発生元のエラーだけを残す。ロガーは Riverpod(`loggerProvider`)から受ける | 該当の処理が無い、または呼び出し側が受け持つ |
| NFR-02 | 多言語: 表示する文字列は言語ファイル(slang)に置き、`localeProvider` で選ぶ | 画面の文字列を持たない、または対象外 |
| NFR-03 | バレルファイル: 使う側は 1 行の import で解決できる | `lib/report_view.dart` ほか |
| NFR-04 | JSON 化: 公開するクラスのインスタンスを、エラー追跡のために JSON にできる(復元の目的では使わない) | 必要な型だけ(各型の `toJson`) |
| NFR-05 | テスト: 通常のテストを持つ。サーバーを使うテストは `--exclude-tags server` で除外できる | 4 件(5 節) |
| NFR-06 | 依存の向き: 上から下への一方向だけ | 2.2 のとおり |
| NFR-07 | 生成物は手で編集しない | 生成の入口(`gql/*.yaml`・`tools/entity_gen`・`dart run slang`)から再生成する |

## 5. 検証(テストが確かめている要求)

テストファイル 1 件、テストケース 4 件。

- `test/report_view_test.dart`
  - 見本の帳票を、データと言語で表示する(PDF と同じ文字)
  - データを表示しないときは、値のパスを出す。要素の組み立てを差し込める
  - バーコード: 黒い部分を描く。書き込めないデータは印を出す。人が読める文字を下に出す
  - 色の読み取り

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
