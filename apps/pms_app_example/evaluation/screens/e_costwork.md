# 実績の原価(台帳・編集)(/e/costwork)

- 機能: cost
- 画面のコード: VW

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/cost_model/lib/src/graphql/cost_work_record_page/cost_work_record_page_read.graphql
	- transWorkRecordId / 作業実績ID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- transWorkPlanId / 作業指示ID [定義:無 必要:無]
	- itemId / 作った品目ID [定義:無 必要:無]
	- quantity / 作業実績の数量 [定義:有 必要:有]
	- producedQuantity / 作ったロット(+ の行)の数量の合計 [定義:有 必要:有]
	- materialAmount / 投入した材料の評価額の合計(支給品は 0 円) [定義:有 必要:有]
	- materialLineCount / 投入した材料の払出の行の数 [定義:有 必要:有]
	- hasSuppliedMaterial / 支給品(社外の所有物・譲渡で自社の物になった材料)を投入した [定義:有 必要:有]
	- processCost / 工程の原価(数量 × 作業の標準の原価) [定義:有 必要:有]
	- totalCost / 作業実績の原価(材料 + 工程) [定義:有 必要:有]
	- unitCost / 作ったロットの単価(作業実績の原価 ÷ 作ったロットの数量。作ったロットが無いときは NULL) [定義:有 必要:有]

## 共通列
- 必要: symbol
- 含む: symbol
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: has_supplied_material, item, material_amount, material_line_count, process_cost, produced_quantity, quantity, symbol, total_cost, unit_cost, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, symbol, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
- プロパティ/quantity: 未実施
- プロパティ/producedQuantity: 未実施
- プロパティ/materialAmount: 未実施
- プロパティ/materialLineCount: 未実施
- プロパティ/hasSuppliedMaterial: 未実施
- プロパティ/processCost: 未実施
- プロパティ/totalCost: 未実施
- プロパティ/unitCost: 未実施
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
