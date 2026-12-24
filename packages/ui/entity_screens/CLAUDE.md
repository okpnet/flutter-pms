# entity_screens

実体の定義から台帳・編集の画面を作る UI 基盤。使い方は `packages/features/CLAUDE.md` の「実体の画面(entity_screens)」を参照。`packages/features/CLAUDE.md` の[規則/仕様]を適用する。

## 別の機能が足す行の操作
`EntityCatalog.contributeRowActions(実体のキー, 行の操作)` で、別の機能が、相手の実体の台帳へ行の操作を足せる(実体の登録の前後どちらでもよい。同じキーは 1 つ。`EntityFeatureModule.rowActionContributions` が呼ぶ)。足された操作は、登録簿の取得元を包んだ `RowActionContributedRepository`(定義だけに加える)で出る。名称は `RowAction.labels`(言語コード → 名称)が優先され、無いときは台帳の機能の名称を使う。足す側がアプリに入っていなければ操作は出ない(機能の追加・削除)。
