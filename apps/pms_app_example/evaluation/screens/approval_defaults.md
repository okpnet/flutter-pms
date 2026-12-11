# 承認の標準(/organization/approval-defaults)

- 機能: organization
- 画面のコード: OZ

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/organization_model/lib/src/graphql/approval_defaults_page/approval_defaults_page_read.graphql
	- infoAppId / アプリケーションID [定義:無 必要:無]
	- documentApprovalPatternId / 文書の承認パターン [定義:無 必要:無]
	- orderApprovalPatternId / 受注の承認パターン [定義:無 必要:無]
	- purchaseApprovalPatternId / 発注の承認パターン [定義:無 必要:無]
	- unrecognizedApprovalPatternId / 非計上発注の承認パターン [定義:無 必要:無]
	- shippingOrderApprovalPatternId / 出荷オーダーの承認パターン [定義:無 必要:無]
	- complaintApprovalPatternId / 異常の承認パターン [定義:無 必要:無]
	- disposalApprovalPatternId / 処置の承認パターン [定義:無 必要:無]
	- recurrencePreventionApprovalPatternId / 再発防止の承認パターン [定義:無 必要:無]
	- updateAt / 更新日時 [定義:無 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remove, updateAt
- モレ: historyInfoStaffByUpdateUser, remarks, revision, symbol
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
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
