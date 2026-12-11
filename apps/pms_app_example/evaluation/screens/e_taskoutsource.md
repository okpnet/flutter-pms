# 使える外部委託(台帳・編集)(/e/taskoutsource)

- 機能: production_process
- 画面のコード: TU

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/item_model/lib/src/graphql/task_outsource_available_page/task_outsource_available_page_read.graphql
	- mstrOutsourceAvailableId / 利用可能外部ID [定義:無 必要:無]
	- mstrTaskLocationId / 工程場所ID [定義:無 必要:無]
	- mstrStakeholderId / 利害関係者ID [定義:無 必要:無]
	- deliveryInterval / デリバリー時間 [定義:無 必要:無]
		- seconds [定義:無 必要:無]
		- minutes [定義:無 必要:無]
		- hours [定義:無 必要:無]
		- days [定義:無 必要:無]
		- months [定義:無 必要:無]
		- years [定義:無 必要:無]
	- materialSupply / 資材支給区分 [定義:有 必要:有]
	- paidSupply / 有償支給区分 [定義:有 必要:有]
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
- 表示: delivery_interval, material_supply, paid_supply, remarks, supplier, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): delivery_interval, supplier, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/materialSupply: 未実施
- プロパティ/paidSupply: 未実施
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
