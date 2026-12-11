# 品目の作業単価(台帳・編集)(/e/itemtaskcost)

- 機能: item
- 画面のコード: IC

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/resource_model/lib/src/graphql/item_task_cost_page/item_task_cost_page_read.graphql
	- mstrItemTaskCostId / 品目作業単価ID [定義:無 必要:無]
	- mstrItemId / 品目ID [定義:無 必要:無]
	- mstrTaskLocationId / 工程場所ID [定義:無 必要:無]
	- cost / 単価 [定義:有 必要:有]
	- revision / レビジョン [定義:無 必要:無] (共通列)
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- updateAt / 更新日時 [定義:有 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remarks, remove, revision, symbol, updateAt
- モレ: historyInfoStaffByUpdateUser
- ダブリ: 

## 画面の項目
- 表示: cost, remarks, taskres, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): taskres, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/cost: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
- プロパティ/updateAt: 未実施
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
