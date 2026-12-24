# entity_operation

追記のみの操作(DB の関数を 1 回呼ぶ操作)を、実体の入力画面(`entity_screens`)として出すための共通の部品。返品・支給のように、受注側と発注側に同じ形で現れる操作を、側ごとに作り直さないためのライブラリ。

## 内容
1.  `TradeSide`(受注側・発注側): 明細の実体のキー・操作の実体のキー(`act` + 側 + 操作名)・明細の行の操作(`rowAction`)を、側から決める。
1.  `TradeContext` / `TradeContextSource`: 明細の id から、伝票の id・品目・相手先(顧客・仕入先)を引く。引き方(生成されたモデルの型)だけを、操作の機能が実装する。
1.  `AppendOnlyOperationRepository`: 追記のみの操作の取得元の土台(保存 = DB の関数 1 回。一覧は空・更新と削除は無い)。
1.  `OperationFailure`・`checkOperation`・`translateOperationFailure`: GraphQL の失敗を errcode つきの例外にし、数量の誤り(`OPR02`)を項目のエラー、ほかを種類つきの失敗(`EntityFailureException`)に変える。
1.  `LanguageCodeResolver`・`dictionaryNameOf`: 名称(呼称)を引く言語の ID と、名称の取り出し。

## 使い方
操作の機能(`trade_return`・`trade_supply`)は、操作の実体の定義(手書き)と、`AppendOnlyOperationRepository` の `execute`(DB の関数の呼び出し)と、`EntityFeatureModule.rowActionContributions`(相手の台帳へ足す行の操作)を書く。詳しくは `doc/contents/usage.md`。

##  規則/仕様
1.  ディリクトリ/ファイル
    1.  生成結果のレポートは`doc/log`ディリクトリにファイル名`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  同じ年月日、同じ番号に対する追加変更は`年月日_4桁ゼロ埋の番号_add_1からの連番.md`として保存する。
    1.  生成したライブラリに関する使い方やヘルプなどの使用にかかわるレポートは`doc/contents`に保存する。
    1.  最終的にこの`CLAUDE.md`へ統合される追加、変更の指示は`issue`ディリクトリに`年月日_4桁ゼロ埋の番号.md`として保存する。
        1.  つまり`生成結果のレポート`と連動する。
        1.  `CLAUDE.md`への統合も指示に含める。統合時、削除指示が無い限り`issue`ディリクトリ`doc/log`ディリクトリの中を削除しない。`CLAUDE.md`には変更や追加、削除であることについて記録しない(生成時に`issue`ディリクトリ`doc/log`ディリクトリを参照するため)。
2.  命名規則
    1.  ファイル名、クラス名など名前付けのルールはFlutterの規則、慣例に従う。
    1.  クラス名はデザインパターンがわかる、または意味が通る英語の名詞とする。ただし、`はい/いいえ`のような`isXxxx`などの`is/as/has`の慣例を優先する。
        1.  `Command`などデザインパターンのみの名前だと誤解や衝突を招くため、機能、動きの名詞化したものと組み合わせる。
    1.  プリフィクスにライブラリ名をつけない(BatonLibXXのような)。
3.  バレルファイルを使用する
    1.  バレルファイル`lib/selection_result.dart`にまとめ、使用する側は1行を読み込むだけで解決できるようにする。ライブラリ全体の機能が少ない(10以下)ため、インポートするファイルを分けない。
4.  インスタンスのJSON化
    1.  このライブラリの型はJSONにコンバートできる(`toJson`/`encode`)。エラー追跡と、選択の結果の受け渡しのためで、機能の復元には使わない。
5.  ログを残す
    1.  値オブジェクトのみでログを出さない。形式が合わない JSON は`FormatException`で呼び出し元へ伝える。
6.  GOFデザインパターン
    1.  `Selection`は Value Object(コメントに記載)。

## テスト
`test/entity_operation_test.dart`: 側・行の操作・追記のみの取得元・errcode の変換・GraphQL の失敗の変換・名称の取り出し。


## 規則: プロジェクト間をまたぐ指示
指示や実装が、プロジェクト(アプリ・ライブラリ)をまたいで行われるときの`issue`・`doc/log`の扱い。
1.  指示をしたプロジェクト
    1.  `doc/log`に、指示の内容・指示した先のプロジェクト・実施した結果を記録する。
2.  指示を受けたプロジェクト
    1.  指示の内容と、指示をしたプロジェクトを`issue`に追加する。
    2.  実施した結果を`doc/log`に記録する。
