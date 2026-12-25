# report_designer ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

report_designer: 帳票のデザイナー(GUI)。用紙・文字・ラベル・値・線・枠・表・バーコードをデザインし、多言語の固定ラベルとデータを差し込んで PDF にする。単体のアプリ(tools/report_designer)にも、アプリへの組み込みにも使う。

- 層: ui(UI 基盤)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/ui/report_designer` |
| Dart ファイル(生成物を除く) | 10 |
| `lib/src` の分け方 | `app(2)`、`io(1)`、`view(5)`、`view_model(1)` |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | なし |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `designerLabels` | 関数 | 帳票作成アプリ自身の画面の固定ラベル(日本語・英語)。画面は文字を直接書かず、キーで引く。 | `lib/src/app/designer_labels.dart` |
| `ReportDesignerHost` | クラス | 帳票のデザイナーを、アプリの中の 1 画面として組み込む部品(MaterialApp を持たない)。 | `lib/src/app/report_designer_app.dart` |
| `ReportDesignerApp` | クラス | 帳票のデザイナーの単体のアプリ(`tools/report_designer` が起動する)。 | `lib/src/app/report_designer_app.dart` |
| `ReportFiles` | インターフェイス | 帳票のファイルの出し入れ(選択・読み書き・外部アプリで開く)の窓口。ViewModel はこの型だけを知る | `lib/src/io/report_files.dart` |
| `LocalReportFiles` | クラス | 本番の実装(`file_picker` と `dart:io`)。 | `lib/src/io/report_files.dart` |
| `DesignerScreen` | クラス | 帳票作成の画面(上: 操作 / 左: 部品と重なり / 中央: 用紙 / 右: 項目)。状態・処理は [DesignerViewModel] が持つ。 | `lib/src/view/designer_screen.dart` |
| `DesignerNotice` | 列挙型 | 画面に出す通知の種類(文字にするのは画面。固定ラベルの `notice.<名前>`)。 | `lib/src/view_model/designer_view_model.dart` |
| `ArrangeAxis` | 列挙型 | 整列の向き。最初に選んだ要素(基準)に合わせる。 | `lib/src/view_model/designer_view_model.dart` |
| `DesignerViewModel` | クラス | 帳票作成の ViewModel(MVVM の VM)。帳票の定義・選択・表示の状態と、すべての操作を持ち、画面の部品を知らない。 | `lib/src/view_model/designer_view_model.dart` |

## 4. デザインパターン

| 型 | パターン(コメントの記述) | 定義 |
|---|---|---|
| `ReportFiles` | Facade / Gateway。 | `lib/src/io/report_files.dart` |

## 5. 依存関係

- 依存先(ワークスペース内): `report_view`、`localized_values`、`report_template`、`markdown_pdf`、`undo_redo`、`screen_mvvm`、`theme_lib`
- 利用元: `report_designer_app`(ツール)
- 外部パッケージ: `file_picker`

## 6. 設計上の決定(`CLAUDE.md` より)

- **使い方**: import 'package:report_designer/report_designer.dart';
- **構成(MVVM)**: | 場所 | 内容 |
- **仕様**: **デザインはテーマから**: 画面の色・余白・角丸は `ScreenDesign`(`theme_lib` の画面案のテーマ `openDesignTheme`)。画面に色を直接書かない(用紙の上の色は、帳票のデータとして `#RRGGBB`)。
- **ドキュメント**: 要求仕様・設計記述は、アプリの `tools/report_designer/doc/`(手書き)。決定の経緯は、リポジトリのルートの `issue/202612.md#20261201_0001`・`issue/202612.md#20261201_0004`。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/_shots_test.dart`(1)、`test/designer_host_test.dart`(1)、`test/designer_keys_test.dart`(4)、`test/designer_multi_barcode_test.dart`(11)、`test/designer_screen_test.dart`(5)、`test/designer_sections_test.dart`(4)、`test/designer_view_model_test.dart`(13)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
