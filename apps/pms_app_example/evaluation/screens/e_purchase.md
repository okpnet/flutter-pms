# 発注(台帳・編集)(/e/purchase)

- 機能: purchasing
- 画面のコード: PP

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/purchasing_model/lib/src/graphql/purchase_page/purchase_page_read.graphql
	- transPurchaseId / 発注ID [定義:無 必要:無]
	- stakeholderHistoryId / 発注先履歴ID [定義:無 必要:無]
	- stakeholderId / 発注先ID [定義:有 必要:有]
	- stakeholderContactHistoryId / 発注先窓口履歴ID [定義:無 必要:無]
	- stakeholderContactId / 発注先窓口ID [定義:無 必要:無]
	- purchaseCtrl1 / 発注管理コード1 [定義:無 必要:無]
	- purchaseCtrl2 / 発注管理コード2 [定義:無 必要:無]
	- purchaseCtrl3 / 発注管理コード3 [定義:無 必要:無]
	- registerAt / 登録日 [定義:有 必要:有]
	- purchaseOrderDate / 発注日 [定義:有 必要:有]
	- deadline / 発注期限 [定義:有 必要:有]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- purchase_detail_count [定義:無 必要:無]
		- transPurchaseId [定義:無 必要:無]
	- updateAt / 更新日時 [定義:有 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)
	- update_user [定義:有 必要:無] (共通列)
		- historyId / 履歴ID [定義:無 必要:無]
		- infoStaffId / 担当者ID [定義:無 必要:無]
		- infoCompanyId / 会社ID [定義:無 必要:無]
		- code / 担当者コード [定義:無 必要:無]
		- name [定義:有 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:有 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:有 必要:無]
			- sharedDictionaryBySharedDictionaryPronunciationId [定義:有 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:有]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:有 必要:無]
			- sharedDictionaryBySharedDictionaryNicknameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
		- sex / 性別 [定義:無 必要:無]
		- phone / 電話 [定義:無 必要:無]
		- symbol / リニアシンボル [定義:無 必要:有] (共通列)
		- privatePhone / 緊急電話 [定義:無 必要:無]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: deadline, purchase_amount, purchase_order_date, received_amount, register_at, remarks, stakeholder_id, symbol, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): purchase_amount, received_amount, symbol
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/stakeholderId: 未実施
- プロパティ/registerAt: 未実施
- プロパティ/purchaseOrderDate: 未実施
- プロパティ/deadline: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
- プロパティ/updateAt: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryPronunciationId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.symbol: 未実施
- モデル/共通列(モレ・ダブリ): 未実施
- モデル/画面の項目との一致(モレ・ダブリ): 未実施
- 機能/テーブル・行・セル: NC
	- 2026-12-12T11:26:33.676659 NC [不足・改善] 不足:発注番号、発注明細がわからない 改善:発注をテーブル、明細をテーブルinテーブルで表示
	- 2026-12-12T21:59:37.768292 NC [相違] テーブルライブラリのテーブルinテーブル(子テーブル)で明細を表現してください。タイルではなく、テーブルライブラリのテーブルを使用してください。
- 機能/インプット(テキスト・チェックボックス・セレクトなど): 未実施
- 機能/ダイアログ: 未実施
- 機能/ローディング: 未実施
- 動作/クリック・タップ: 未実施
- 動作/スクロール・スライド: 未実施
- 動作/フォーカス: 未実施
- その他: 未実施
