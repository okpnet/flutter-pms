# 予定明細(台帳・編集)(/e/scheduledetail)

- 機能: resource
- 画面のコード: RH

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/resource_model/lib/src/graphql/inspect_sch_detail_page/inspect_sch_detail_page_read.graphql
	- transInspectSchDetailId / 点検整備予定明細ID [定義:無 必要:無]
	- transInspectSchId / 点検整備予定ID [定義:無 必要:無]
	- transPurchaseDetailId / 発注明細ID [定義:無 必要:無]
	- scheduledStartDate / 開始予定日 [定義:無 必要:無]
	- scheduledEndDate / 終了予定日 [定義:無 必要:無]
	- stakeholderHistoryId / 外部供給者履歴ID [定義:無 必要:無]
	- stakeholderId / 外部供給者ID [定義:無 必要:無]
	- inspectionHistoryId / 点検整備マスタ履歴ID [定義:無 必要:無]
	- inspectionId / 点検整備マスタID [定義:無 必要:無]
	- inspectionFormulaHistoryId / 点検整備項目履歴ID [定義:無 必要:無]
	- inspectionFormulaId / 点検整備項目ID [定義:無 必要:無]
	- inspectionKindHistoryId / 点検整備区分履歴ID [定義:無 必要:無]
	- inspectionKindId / 点検整備区分ID [定義:無 必要:無]
	- inspectionOperationTaskHistoryId / 点検整備運用明細履歴ID [定義:無 必要:無]
	- inspectionOperationTaskId / 点検整備運用明細ID [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:無 必要:無] (共通列)
	- inspection_report_count [定義:無 必要:無]
		- transInspectSchDetailId [定義:無 必要:無]
	- inspect_record_count [定義:無 必要:無]
		- transInspectSchDetailId [定義:無 必要:無]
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
- 表示: end, item, staff, start, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): end, item, staff, start
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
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
