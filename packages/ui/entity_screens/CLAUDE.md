# entity_screens

実体の定義から台帳・編集の画面を作る UI 基盤。使い方は `packages/features/CLAUDE.md` の「実体の画面(entity_screens)」を参照。`packages/features/CLAUDE.md` の[規則/仕様]を適用する。

## 別の機能が足す行の操作
`EntityCatalog.contributeRowActions(実体のキー, 行の操作)` で、別の機能が、相手の実体の台帳へ行の操作を足せる(実体の登録の前後どちらでもよい。同じキーは 1 つ。`EntityFeatureModule.rowActionContributions` が呼ぶ)。足された操作は、登録簿の取得元を包んだ `RowActionContributedRepository`(定義だけに加える)で出る。名称は `RowAction.labels`(言語コード → 名称)が優先され、無いときは台帳の機能の名称を使う。足す側がアプリに入っていなければ操作は出ない(機能の追加・削除)。

## 選択画面の絞り込み
`EntityDefinition.fixedRows`(行の追加・削除をしない。既存の行の値だけ直す。台帳に「新規」、編集画面に削除を出さない)。
`FieldDefinition.pickFilter`(選ぶ台帳の項目 → この画面の項目のキー)を持つ選択方式の参照(`picker`)は、選択画面を開くとき、この画面の今の値で絞った台帳を開く(`EntityEditPage.onPick(entityKey, filter)`。値が空の項目は絞らない)。絞り込みは台帳の画面と同じ(行の項目の値との一致)。取得元が `IFilterableEntityRepository` を実装していれば、絞り込みを取得元(DB)へ渡し、全件を読まない(画面は同じ条件で絞り直す)。

## 検索窓・列の並べ替えを DB へ渡す(件数の多い台帳)
`IQueryableEntityRepository`(`IFilterableEntityRepository` を含む)の `query(EntityQuery)` は、検索窓の文字(`keyword`)・列の並べ替え(`sortKey`・`ascending`)・絞り込み(`filter`)・読む行数の上限(`take`。標準 500)を受け取り、`EntityPage`(`records` と、条件に合う全件数 `total`)を返す。台帳の画面は、**最初の読み込み(検索・並べ替えなし)で `total` が行数より多いときだけ**、検索窓(入力が止まって 350 ms 後)・列の並べ替え(`AfterSortEvent`)のたびに問い合わせ直す。全件が読めているときは、これまでどおり画面が絞る・並べる(参照の名称も検索できる)。問い合わせ直すときの検索は、取得元が決めた列の部分一致になる(例: 返品の履歴は コード・理由・シンボル・品目コード・品目の名称と読み。名称は DB のビューの `item_search_text` 列 = 品目コードと全言語の名称・読みをつないだ文字。DB の関数 `item_search_text(品目の ID)`)。取得元が持たない列の並べ替えは既定のまま。件数の文は `total` を出す。行の操作を足した包み(`RowActionContributedRepository`)は、元が実装していなければ全件を読んで返す(動きは変わらない)。木の台帳は対象外。表の中の表(`EntityNestedPage`)も、親の取得元が問い合わせに対応し、親が最初の 100 件を超えるときだけ、親を 100 件ずつ読み(`nestedLoadMore`)、子は表示する親の分だけ `EntityQuery.parentIds` でまとめて読み、検索窓は親と子の両方の検索を DB へ渡して合わせる(子に合った親は `EntityQuery.ids` で引く)。最初の `take` 件を超える行は、台帳の上部の「さらに○件を読み込む」(`listLoadMore`。`EntityQuery.skip` で続きを足す。検索・並べ替えは保つ)で読む。最初の読み込みに戻る(検索・並べ替えの変更・編集後の再読み込み)と、先頭の `take` 件から読み直す。

## 読み込み失敗のログ
台帳(`EntityListPage`)・表の中の表(`EntityNestedPage`)・編集(`EntityEditPage`。子・関連の一覧を含む)が読み込みに失敗したとき、画面は「読み込めません」とだけ出し、原因は共通の部品 `logLoadFailure`(`lib/src/pages/load_failure_log.dart`)がログに残す。ロガーは Riverpod の `loggerProvider`(`ProviderScope` が無いときは何もしない)。メッセージの先頭は `[entity_screens]`、画面の実体のキーを含む。同じエラーのオブジェクトは再描画しても 1 度だけ。

## 選択肢の多言語化
`FieldDefinition.optionLabels`(値 → (言語コード → 文))は、選択方式(`FieldKind.choice`)の選択肢の表示の文を言語ごとに持つ。保存する値・検証(`options`)は変えず、画面に出す文だけを `FieldDefinition.optionLabel(値, 言語コード)` で引く(その言語が無ければ日本語、それも無ければ値そのまま)。編集の入力・読み取り専用の表示・台帳の種別のチップに使う。台帳の表のセルは未対応(値のまま)。

## 小数の桁の検査
数値の項目の `FieldDefinition.scale`(DB の列の小数の桁数)を超える入力は、保存すると DB に丸められて残る(エラーにならない)ため、取得元の検証で拒否する(`EntityFieldError.tooManyDecimals`。末尾の 0 は数えない)。小数が要る数量の項目(例: 部品表の所要量 `numeric(14,6)`)に付ける。
