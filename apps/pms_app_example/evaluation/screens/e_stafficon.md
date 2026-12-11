# 担当者のアイコン(台帳・編集)(/e/stafficon)

- 機能: organization
- 画面のコード: OI

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/organization_model/lib/src/graphql/staff_icon_page/staff_icon_page_read.graphql
	- infoStaffIconId / アイコンID [定義:無 必要:無]
	- staffId / 担当者ID [定義:無 必要:無]
	- staffHistoryId / 担当者履歴ID [定義:無 必要:無]
	- names / 名称 [定義:無 必要:無]
	- labels [定義:有 必要:有]
		- sharedAppellationsId / 呼称セットID [定義:無 必要:無]
		- sharedDictionaryBySharedDictionaryNameId [定義:有 必要:有]
			- sharedDictionaryId / 共有辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- dictionaryValue / 値 [定義:有 必要:有]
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
	- transFileId / ファイルID [定義:無 必要:無]
	- file [定義:無 必要:無]
		- transFileId / ファイルID [定義:無 必要:無]
		- name / ファイル名 [定義:無 必要:無]
		- mediaType / メディアタイプ [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:有 必要:有] (共通列)
	- updateAt / 更新日時 [定義:有 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remarks, remove, symbol, updateAt
- モレ: historyInfoStaffByUpdateUser, revision
- ダブリ: 

## 画面の項目
- 表示: file, name, remarks, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): file, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/labels.sharedDictionaryBySharedDictionaryNameId.value.nodes.dictionaryValue: 未実施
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
