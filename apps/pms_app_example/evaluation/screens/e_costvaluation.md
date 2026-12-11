# 在庫評価額の一覧(台帳・編集)(/e/costvaluation)

- 機能: cost
- 画面のコード: VV

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/cost_model/lib/src/graphql/cost_item_valuation_page/cost_item_valuation_page_read.graphql
	- itemId / 品目ID [定義:無 必要:無]
	- itemSymbol / 品目のシンボル [定義:無 必要:無]
	- itemCode / 品目コード [定義:無 必要:無]
	- quantity / 現在庫の数量(社外の所有物を含む) [定義:有 必要:有]
	- evaluatedQuantity / 評価の対象の数量 [定義:有 必要:有]
	- externalQuantity / 社外の所有物の数量 [定義:有 必要:有]
	- amount / 在庫評価額 [定義:有 必要:有]

## 共通列
- 必要: 
- 含む: 
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: amount, evaluated_quantity, external_quantity, item, quantity, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/quantity: 未実施
- プロパティ/evaluatedQuantity: 未実施
- プロパティ/externalQuantity: 未実施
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
