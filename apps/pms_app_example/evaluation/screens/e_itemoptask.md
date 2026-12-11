# 品目工程運用明細(台帳・編集)(/e/itemoptask)

- 機能: item
- 画面のコード: IP

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/item_model/lib/src/graphql/item_operation_task_page/item_operation_task_page_read.graphql
	- mstrItemOperationTaskId / 品目工程運用明細ID [定義:無 必要:無]
	- mstrOperationTaskId / 工程運用明細ID [定義:無 必要:無]
	- mstrItemId / 品目ID [定義:有 必要:有]
	- sequence / 順 [定義:有 必要:有]
	- defaultInterval / 標準時間 [定義:無 必要:無]
		- seconds [定義:無 必要:無]
		- minutes [定義:無 必要:無]
		- hours [定義:無 必要:無]
		- days [定義:無 必要:無]
		- months [定義:無 必要:無]
		- years [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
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
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- モレ: revision
- ダブリ: 

## 画面の項目
- 表示: default_interval, mstr_item_id, remarks, sequence, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): default_interval
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/mstrItemId: 未実施
- プロパティ/sequence: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
- プロパティ/updateAt: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.name.sharedDictionaryBySharedDictionaryPronunciationId.value.nodes.dictionaryValue: 未実施
- プロパティ/update_user.symbol: 未実施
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
