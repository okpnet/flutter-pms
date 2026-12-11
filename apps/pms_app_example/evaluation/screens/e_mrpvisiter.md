# ビジター品目(台帳・編集)(/e/mrpvisiter)

- 機能: work_record
- 画面のコード: WM

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/work_record_model/lib/src/graphql/mrp_visiter_item_page/mrp_visiter_item_page_read.graphql
	- transVisiterId [定義:無 必要:無]
	- itemId [定義:無 必要:無]
	- itemCount [定義:有 必要:有]
	- finished [定義:有 必要:有]
	- quantity [定義:有 必要:有]
	- release [定義:無 必要:無]
	- openComplaintCount [定義:無 必要:無]
	- held [定義:無 必要:無]

## 共通列
- 必要: symbol
- 含む: 
- モレ: symbol
- ダブリ: 

## 画面の項目
- 表示: finished, item, item_count, quantity, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): item, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/itemCount: 未実施
- プロパティ/finished: 未実施
- プロパティ/quantity: 未実施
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
