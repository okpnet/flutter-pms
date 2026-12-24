# entity_screens

実体の定義から台帳・編集の画面を作る UI 基盤。使い方は `packages/features/CLAUDE.md` の「実体の画面(entity_screens)」を参照。`packages/features/CLAUDE.md` の[規則/仕様]を適用する。

## 別の機能が足す行の操作
`EntityCatalog.contributeRowActions(実体のキー, 行の操作)` で、別の機能が、相手の実体の台帳へ行の操作を足せる(実体の登録の前後どちらでもよい。同じキーは 1 つ。`EntityFeatureModule.rowActionContributions` が呼ぶ)。足された操作は、登録簿の取得元を包んだ `RowActionContributedRepository`(定義だけに加える)で出る。名称は `RowAction.labels`(言語コード → 名称)が優先され、無いときは台帳の機能の名称を使う。足す側がアプリに入っていなければ操作は出ない(機能の追加・削除)。

## 小数の桁の検査
数値の項目の `FieldDefinition.scale`(DB の列の小数の桁数)を超える入力は、保存すると DB に丸められて残る(エラーにならない)ため、取得元の検証で拒否する(`EntityFieldError.tooManyDecimals`。末尾の 0 は数えない)。小数が要る数量の項目(例: 部品表の所要量 `numeric(14,6)`)に付ける。
