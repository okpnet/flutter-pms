# 担当者の実効アクセスパス(台帳・編集)(/e/effectiveaccesspath)

- 機能: access_control
- 画面のコード: XE

## モデルのプロパティ(物理名 / 論理名 / 画面に定義 / 画面に必要)
- packages/model_providers/access_control_model/lib/src/graphql/staff_effective_access_path_page/staff_effective_access_path_page_read.graphql
	- infoStaffId [定義:無 必要:無]
	- staffCode [定義:無 必要:無]
	- staffSymbol [定義:無 必要:無]
	- infoAccessPathId [定義:無 必要:無]
	- accessPathSymbol [定義:無 必要:無]
	- usecasePath [定義:無 必要:無]
	- infoAppId [定義:無 必要:無]
	- canWrite [定義:有 必要:有]
	- fromDepartment [定義:有 必要:有]
	- fromStaff [定義:有 必要:有]

## 共通列
- 必要: 
- 含む: 
- モレ: 
- ダブリ: 

## 画面の項目
- 表示: access_path, can_write, from_department, from_staff, staff, update_at, update_user_name, update_user_pronunciation
- モデルに無い(モレ): access_path, staff, update_at, update_user_name, update_user_pronunciation
- 重複して結び付く(ダブリ): 

## テストの実行(履歴)
- プロパティ/canWrite: 未実施
- プロパティ/fromDepartment: 未実施
- プロパティ/fromStaff: 未実施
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
