# 文書の設定(/auth/admin/document-settings)

- 機能: document_settings
- 画面のコード: DS

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/document_approval_model/lib/src/graphql/app_settings_page/app_settings_page_read.graphql
	- infoAppId / アプリケーションID [定義:無 必要:無]
	- name / アプリケーション名 [定義:無 必要:無]
	- symbol / リニアシンボル [定義:無 必要:有] (共通列)
	- revision / レビジョン [定義:無 必要:無] (共通列)
	- settings / アプリの設定(JSON。接続後に効く設定。version と機能ごとのキー。stamp は承認スタンプの標準の様式、pdf は PDF の出力のテーマ・ヘッダ・フッタの標準) [定義:無 必要:無]
	- updateAt / 更新日時 [定義:無 必要:有] (共通列)
	- remove / 削除 [定義:無 必要:無] (共通列)

## 共通列
- 必要: historyInfoStaffByUpdateUser, remarks, remove, revision, symbol, updateAt
- 含む: remove, revision, symbol, updateAt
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
