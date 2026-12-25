# entity_screens

実体の定義から台帳・編集の画面を作る UI 基盤。使い方は `packages/features/CLAUDE.md` の「実体の画面(entity_screens)」を参照。`packages/features/CLAUDE.md` の[規則/仕様]を適用する。

## 別の機能が足す行の操作
`EntityCatalog.contributeRowActions(実体のキー, 行の操作)` で、別の機能が、相手の実体の台帳へ行の操作を足せる(実体の登録の前後どちらでもよい。同じキーは 1 つ。`EntityFeatureModule.rowActionContributions` が呼ぶ)。足された操作は、登録簿の取得元を包んだ `RowActionContributedRepository`(定義だけに加える)で出る。名称は `RowAction.labels`(言語コード → 名称)が優先され、無いときは台帳の機能の名称を使う。足す側がアプリに入っていなければ操作は出ない(機能の追加・削除)。

## 選択画面の絞り込み
`EntityDefinition.fixedRows`(行の追加・削除をしない。既存の行の値だけ直す。台帳に「新規」、編集画面に削除を出さない)。
`FieldDefinition.pickFilter`(選ぶ台帳の項目 → この画面の項目のキー)を持つ選択方式の参照(`picker`)は、選択画面を開くとき、この画面の今の値で絞った台帳を開く(`EntityEditPage.onPick(entityKey, filter)`。値が空の項目は絞らない)。絞り込みは台帳の画面と同じ(行の項目の値との一致)。取得元が `IFilterableEntityRepository` を実装していれば、絞り込みを取得元(DB)へ渡し、全件を読まない(画面は同じ条件で絞り直す)。

## 小数の桁の検査
数値の項目の `FieldDefinition.scale`(DB の列の小数の桁数)を超える入力は、保存すると DB に丸められて残る(エラーにならない)ため、取得元の検証で拒否する(`EntityFieldError.tooManyDecimals`。末尾の 0 は数えない)。小数が要る数量の項目(例: 部品表の所要量 `numeric(14,6)`)に付ける。
