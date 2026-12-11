# 通知(/announcements)

- 機能: announcement
- 画面のコード: JL

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/announcement_model/lib/src/graphql/announcement_page/announcement_page_read.graphql
	- transAnnouncementId / 通知ID [定義:無 必要:無]
	- toStaffId / 担当者ID [定義:無 必要:無]
	- category / 通知区分 [定義:無 必要:無]
	- isRead / 既読 [定義:無 必要:無]
	- expirationDate / 削除予定 [定義:無 必要:無]
	- targetSymbol / 通知の対象(対象の表の symbol。外部キーではない。アプリは symbol のショートカットで画面へ進む) [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- updateAt / 更新日時 [定義:無 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)
	- titleLabel [定義:無 必要:無]
		- transLabelId / ラベル辞書ID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- labelValue / 値 [定義:無 必要:無]
	- messageText [定義:無 必要:無]
		- transTextId / テキストID [定義:無 必要:無]
		- value [定義:無 必要:無]
			- nodes [定義:無 必要:無]
				- textValue / テキスト [定義:無 必要:無]

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, symbol, updateAt
- 含む: remove, symbol, updateAt
- モレ: historyInfoStaffByUpdateUser, remarks
- ダブリ: 

## 画面の項目
- 表示: 
- モデルに無い(モレ): 
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/symbol: 未実施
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
