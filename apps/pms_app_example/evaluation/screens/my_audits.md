# 自分の監査(/quality/my-audits)

- 機能: quality
- 画面のコード: QY

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/quality_model/lib/src/graphql/audit_assignment_page/audit_assignment_page_read.graphql
	- transAuditorId / 監査員ID [定義:無 必要:無]
	- staffId / 監査員(担当者)ID [定義:無 必要:無]
	- transAuditDetailsId / 監査実施詳細ID [定義:無 必要:無]
	- transAuditId / 監査ID [定義:無 必要:無]
	- transAuditTeamId / チームID [定義:無 必要:無]
	- auditStdId / 監査標準ID [定義:無 必要:無]
	- scheduledAt / 予定日時 [定義:無 必要:無]
	- expectedEndAt / 終了予定日時 [定義:無 必要:無]
	- performedDate / 実施日 [定義:無 必要:無]
	- endedAt / 終了日時 [定義:無 必要:無]
	- isPlanned / 未着手(実施日も終了日時も無い) [定義:無 必要:無]
	- isInProgress / 実施中(実施日があり、終了日時が無い) [定義:無 必要:無]
	- isDone / 完了(終了日時がある) [定義:無 必要:無]
	- isOverdue / 予定超過(未着手で、予定日時を過ぎている) [定義:無 必要:無]
	- itemCount / 項目数 [定義:無 必要:無]
	- answeredCount / 入力済みの項目数(値または所見がある) [定義:無 必要:無]
	- complaintCount / 異常の件数 [定義:無 必要:無]
	- statusLabelJa / 状態の文字(日本語) [定義:無 必要:無]
	- statusLabelEn / 状態の文字(English) [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)

## 共通列
- 必要: symbol
- 含む: symbol
- モレ: 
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
