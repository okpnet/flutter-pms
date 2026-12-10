# 監査標準項目(台帳・編集)(/e/auditstdcheck)

- 機能: quality_common
- 画面のコード: CA

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/quality_model/lib/src/graphql/audit_std_checkitem_page/audit_std_checkitem_page_read.graphql
	- mstrAuditStdCheckitemId / 項目ID [定義:無 必要:無]
	- mstrAuditStdId / 監査標準ID [定義:有 必要:有]
	- code / 監査標準項目コード [定義:有 必要:有]
	- controlCode / 管理コード [定義:有 必要:有]
	- labels [定義:有 必要:無]
		- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryPronunciationId [定義:無 必要:無]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNicknameId [定義:無 必要:無]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:無 必要:無]
	- detailTexts [定義:有 必要:無]
		- sharedTextId / 共有テキストID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- charCount / 文字数 [定義:無 必要:無]
				- leadText / 導入文 [定義:無 必要:無]
	- typeClass / 型 [定義:無 必要:無]
	- formulaClass / 式 [定義:無 必要:無]
	- argClass / 引数 [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- updateAt / 更新日時 [定義:無 必要:無] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)
	- update_user [定義:無 必要:無] (共通列)
		- historyId / 履歴ID [定義:無 必要:無]
		- infoStaffId / 担当者ID [定義:無 必要:無]
		- infoCompanyId / 会社ID [定義:無 必要:無]
		- code / 担当者コード [定義:無 必要:無]
		- name [定義:無 必要:無]
			- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryNameId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
			- sharedDictionaryBySharedDictionaryPronunciationId [定義:無 必要:無]
				- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
				- value [定義:無 必要:無]
					- nodes [定義:無 必要:無]
						- dictionaryValue / 値 [定義:無 必要:無]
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
- 表示: code, control_code, detail, expr, mstr_audit_std_id, name, nickname, pronunciation, remarks
- モデルに無い(モレ): expr
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/mstrAuditStdId: 未実施
- プロパティ/code: 未実施
- プロパティ/controlCode: 未実施
- プロパティ/symbol: 未実施
- プロパティ/remarks: 未実施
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
