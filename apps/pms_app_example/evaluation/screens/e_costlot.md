# ロットの評価額(台帳・編集)(/e/costlot)

- 機能: cost
- 画面のコード: VL

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/cost_model/lib/src/graphql/cost_visiter_valuation_page/cost_visiter_valuation_page_read.graphql
	- transVisiterId / 棚ビジターID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- itemId / 品目ID [定義:無 必要:無]
	- itemCode / 品目コード [定義:無 必要:無]
	- quantity / 数量 [定義:有 必要:有]
	- held / 仮止め中(出庫許可なし・未完了の異常あり) [定義:有 必要:有]
	- externalOwned / 社外の所有物(顧客・発注先の物。評価しない) [定義:有 必要:有]
	- transferred / 譲渡で自社の物になった(支給の company_owns。0 円) [定義:有 必要:有]
	- evaluated / 評価の対象(社外の所有物でない) [定義:有 必要:有]
	- unitCost / 品目の標準原価 [定義:有 必要:有]
	- unitValue / ロットの単価(評価しないときは NULL) [定義:有 必要:有]
	- amount / 評価額(数量 × 単価。評価しないときは 0) [定義:有 必要:有]

## 共通列
- 必要: symbol
- 含む: symbol
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: amount, evaluated, external_owned, held, item, quantity, symbol, transferred, unit_cost, unit_value, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, symbol, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/quantity: 未実施
- プロパティ/held: 未実施
- プロパティ/externalOwned: 未実施
- プロパティ/transferred: 未実施
- プロパティ/evaluated: 未実施
- プロパティ/unitCost: 未実施
- プロパティ/unitValue: 未実施
- プロパティ/amount: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: 未実施
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: 未実施
