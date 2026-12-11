# 標準原価の一覧(台帳・編集)(/e/costunit)

- 機能: cost
- 画面のコード: VU

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/cost_model/lib/src/graphql/cost_item_unit_page/cost_item_unit_page_read.graphql
	- itemId / 品目ID [定義:無 必要:無]
	- itemSymbol / 品目のシンボル [定義:無 必要:無]
	- itemCode / 品目コード [定義:無 必要:無]
	- purchaseCost / 購入品の単価(優先順位が最も小さい仕入先。仕入先が無いときは 0) [定義:有 必要:有]
	- productionCost / 生産コスト(品目の工程ごとの原価の合計) [定義:有 必要:有]
	- componentCost / 下位の部品の原価(部品表を展開した 数量 × (購入品 + 生産コスト) の合計) [定義:有 必要:有]
	- unitCost / 標準原価(購入品 + 生産コスト + 下位の部品) [定義:有 必要:有]
	- hasSupplier / 仕入先がある [定義:有 必要:有]
	- hasComponents / 部品表に下位の部品がある [定義:有 必要:有]
	- rateMissing / 仕入先の単価を換算するレートが無い(購入品の単価を 0 として計算している) [定義:有 必要:有]

## 共通列
- 必要: 
- 含む: 
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: component_cost, has_components, has_supplier, item, production_cost, purchase_cost, rate_missing, unit_cost, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/purchaseCost: 未実施
- プロパティ/productionCost: 未実施
- プロパティ/componentCost: 未実施
- プロパティ/unitCost: 未実施
- プロパティ/hasSupplier: 未実施
- プロパティ/hasComponents: 未実施
- プロパティ/rateMissing: 未実施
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
