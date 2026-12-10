# 監査の実施(/quality/audit-run)

- 機能: quality
- 画面のコード: QX

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/quality_model/lib/src/graphql/audit_detail_page/audit_detail_page_read.graphql
	- transAuditDetailsId / 監査実施詳細ID [定義:無 必要:無]
	- transAuditId / 監査ID [定義:無 必要:無]
	- auditStdHistoryId / 監査標準履歴ID [定義:無 必要:無]
	- auditStdId / 監査標準ID [定義:無 必要:無]
	- transAuditTeamId / チームID [定義:無 必要:無]
	- labels [定義:無 必要:無]
		- transLabelId / ラベル辞書ID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- labelValue / 値 [定義:無 必要:無]
	- conclusionText [定義:無 必要:無]
		- transTextId / テキストID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- textValue / テキスト [定義:無 必要:無]
	- audit [定義:無 必要:無]
		- transAuditId / 監査ID [定義:無 必要:無]
		- labels [定義:無 必要:無]
			- transLabelId / ラベル辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- labelValue / 値 [定義:無 必要:無]
	- team [定義:無 必要:無]
		- transAuditTeamId / チームID [定義:無 必要:無]
		- labels [定義:無 必要:無]
			- transLabelId / ラベル辞書ID [定義:無 必要:無]
			- value [定義:無 必要:無]
				- nodes [定義:無 必要:無]
					- labelValue / 値 [定義:無 必要:無]
	- scheduledAt / 予定日時 [定義:無 必要:無]
	- expectedEndAt / 終了予定日時 [定義:無 必要:無]
	- performedDate / 実施日 [定義:無 必要:無]
	- endedAt / 終了日時 [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- remarks / 備考 [定義:無 必要:無] (共通列)
	- updateAt / 更新日時 [定義:無 必要:無] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: remarks, remove, symbol, updateAt
- モレ: historyInfoStaffByUpdateUser
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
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
