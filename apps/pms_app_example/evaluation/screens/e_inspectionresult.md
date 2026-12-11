# 点検実施(台帳・編集)(/e/inspectionresult)

- 機能: resource
- 画面のコード: RU

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/resource_model/lib/src/graphql/inspect_record_page/inspect_record_page_read.graphql
	- transInspectRecordId / 点検整備実施ID [定義:無 必要:無]
	- transInspectSchDetailId / 点検整備予定明細ID [定義:無 必要:無]
	- implementStartDate / 実施開始日 [定義:無 必要:無]
	- implementStopDate / 実施終了日 [定義:無 必要:無]
	- resultValue / 測定値 [定義:無 必要:無]
	- result / 結果 [定義:有 必要:有]
	- resultState / 結果ステータス [定義:無 必要:無]
	- noteTexts [定義:無 必要:無]
		- transTextId / テキストID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- charCount / 文字数 [定義:無 必要:無]
				- leadText / 導入文 [定義:無 必要:無]
	- stakeholderId / 利害関係者ID [定義:無 必要:無]
	- stakeholderHistoryId / 利害関係者履歴ID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:無 必要:無] (共通列)
	- inspection_report_count [定義:無 必要:無]
		- transInspectRecordId [定義:無 必要:無]
	- inspect_imp_file_count [定義:無 必要:無]
		- transInspectRecordId [定義:無 必要:無]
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
- 表示: date, note, result, staff, update_at, update_user_name, update_user_pronunciation, value
- モデルに無い(モレ): date, note, staff, value
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/result: 未実施
- プロパティ/symbol: 未実施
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
