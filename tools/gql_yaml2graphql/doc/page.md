#  GoRoutePage
##  定義
### サフィックスの定義
1.  台帳(別名:項目)
    +   一覧、目録、便覧。表示のみ。操作:R。view.yaml:~Page
    +   区分・種類・設定の台帳に限り「項目」とも呼ぶ。「項目」は台帳の別名で、画面の型・view.yamlは台帳と同じ
    +   共通定義(~ReadFields)の読み込み側も「項目」と呼ぶ(例: 住所項目[AddressReadFields])。書き込み側(~EditFields)は「情報」と呼ぶ(例: 住所情報[AddressEditFields])
1.  体系
    +   木構造。表示のみ。操作:R。view.yaml:~Page。親の付け替え(ドラッグ&ドロップ)は、ツリー行を直接更新する「体系情報」(~TreePageEdit、要件0054)で行う
1.  情報
    +   変更可能な定義、詳細。操作:E(RFE含む)。view.yaml:~PageEdit
1.  明細
    +   台帳の1レコードに従属する子群(1対NのN)の一覧。親の~PageEditの部品であり、独立したページではない。view.yaml:親の子(toMany、`editable: false`)
    +   子レコードの本体は編集しない。できる操作は次の3つだけ
        1.  追加: 既存の子レコードを選んで親の子群へ紐付ける(割り当て)。子の新規作成は、子の「XX情報」へ遷移して行う
        1.  削除: 親の子群から外す。子レコード自体を削除(論理削除)するかどうかは、親ごとの定義に依存する(削除方式のタグ、下記)
        1.  表示順の変更: 順を持つ明細は、順の列が必ずある(順のタグ、下記)
    +   明細の記法: 明細名の後ろにタグを付ける。例: `承認者明細〔解除〕順:sequence`
        1.  削除方式のタグ(必須)。view.yamlの`onRemove`に対応する

            | タグ | 意味 | 書き込み先 | onRemove |
            |---|---|---|---|
            | 〔解除〕 | 紐付けを外す。子レコードは残る | 中間テーブルの行の削除、または子のFKをnull | unlink |
            | 〔論理削除〕 | 子群から外すと同時に、子レコードも論理削除する | 子の`remove = true` | softDelete |

            -   判断基準: 子が親にしか属さない(FKがNOT NULL)なら解除できないので〔論理削除〕。子が複数の親から共有されるなら〔解除〕
            -   〔論理削除〕は子への書き込みだが、子の本体は編集しない。書き込むのは子の`remove`列だけ(例外)
        1.  順のタグ(順を持つ明細だけ): `順:<列名>`。順を持たない明細は書かない
            -   列名は`sequence`、論理名は「順」、型はSMALLINT、NOT NULL、昇順。既存のDBの規約に合わせ、新規テーブルも同じにする
            -   1から始まる連番とし、同じ親の子群の中で重複させない
            -   置き場所は、紐付けを表す側のテーブル(中間テーブル、または親が持つ子テーブルのFK側)。子の本体を書き換えずに順だけを更新できる位置
            -   欠番を許可しない。順の変更・子の追加・子の解除/削除のたびに、同じ親の子群の`sequence`を1からの連番へ再割り当てする(追加は末尾の番号)
    +   子レコードの新規作成・編集・削除は、子の「XX情報」の責任とする
    +   親とともに編集する子(住所・呼称セット等の共通部品。`editable: true`)は明細ではない
1.  登録
    +   実績・記録の追加(追加のみ。更新しない)。操作:E。view.yaml:~PageEdit
### 箇条書きの定義
見出し(#)   大分類
1.  小分類名、または参照。無い場合もあり得る
+   ページ
+   `[ノード名,...]`: 対応するviews(`source/views/`)のトップノード。複数のときはカンマで区切る(例: `[ItemKindPage,ItemKindReadFields]`)。同じノードを複数の場所に書くときは共有
+   `取込:<名前>`: 他の項目を取り込む(view.yamlの`<<`による子としての流用)
+   `<!--DB要: ...-->`: DBの変更が必要、または要件が未確定で、viewsを未定義(スキップ)の項目。理由は`doc/log/0055_page_views_review_log.md`
### 命名の対応(要件0055)
+   サフィックスと、viewsのノードの種類を対応させる: 台帳・体系・項目・明細 → ~Page / ~ReadFields(kind: read)、情報・登録 → ~PageEdit / ~EditFields(kind: edit)
+   ページIDは`<名詞>Page`/`<名詞>PageEdit`。名詞はテーブル名の単数形をPascalCaseにしたものを基本とする(例: trans_inspect_sch_detail → InspectSchDetail)
+   雛形は`dart run tool/scaffold_view.dart <テーブル>:<名前>[:<親を指す列>]`で出力し、レビューして直す
##  共通
### 全共通
+  更新者項目[UpdateStaffReadFields]<!--更新した担当者のスナップショット-->  
+  住所項目[AddressReadFields]
    +   住所情報[AddressEditFields]
+  単位項目[UnitReadFields]<!--単位の選択-->
+  ファイル項目[FileReadFields]
    +  ファイル台帳[FilePage]
        +  ファイル情報[FilePageEdit]
### マスタ・インフォメーション共通
+   呼称セット項目[AppellationLabelsReadFields]
    +  呼称セット情報[AppellationLabelsEditFields]<!--名前、読み、略称のセット-->
        +  名前辞書項目[FixLabelReadFields]
            +  名前辞書情報[FixLabelEditFields]
        +  読み辞書項目[FixLabelReadFields]
            +  読み辞書情報[FixLabelEditFields]
        +  略称辞書項目[FixLabelReadFields]
            +  略称辞書情報[FixLabelEditFields]
+   共有テキスト項目[FixTextReadFields]
    +   共有テキスト情報[FixTextEditFields]
+   言語コード情報[LanguageCodeEditFields]

### トラザクション共通
+  ラベル項目[FlexibleLabelReadFields]
    +   言語別ラベル情報[FlexibleLabelEditFields]
+  テキスト項目[FlexibleTextReadFields]
    +   言語別テキスト情報[FlexibleTextEditFields]
+  承認経路実施項目[TransApprovalPatternReadFields]<!--文書・異常報告等が参照する承認パターンの写し(trans_approval_pattern)-->
+  承認経路項目[ApprovalOperationReadFields]
+  承認経路台帳[ApprovalOperationPage]
    +   承認経路情報[ApprovalOperationPageEdit]
        +   承認明細[ApprovalDetailReadFields]
        +   承認明細情報[ApprovalDetailEditFields]
            +   承認[ApprovalReadFields]
            +   承認情報[ApprovalEditFields]
##  システム
1.  単位
    +   単位台帳[UnitPage]
        +   単位情報[UnitPageEdit]
##  会社情報
1. 会社
    +   会社台帳[CompanyPage]<!--統計情報(集計の表示)は、集計のビュー・テーブルが無いため未定義。DB要: doc/log/0055 参照-->
        +   会社情報[CompanyPageEdit]
            +   提供項目[ProvisionPage]
                +   提供情報[ProvisionPageEdit]
    +   役職台帳[PositionPage]
        +   役職情報[PositionPageEdit]
        +   役職割当明細[AssignPage]
            +   役職割当情報[AssignPageEdit]
1.  事業所
    +   事業所台帳[OfficePage]
        +   事業所情報[OfficePageEdit]
        +   事業所の登録[OfficePageCreate]<!--書き込み: 入れ子のミューテーション-->
        +   事業所の住所の更新[OfficeAddressPageEdit]
        +   事業所の住所の登録[OfficeAddressPageCreate]
        +   事業所の呼称の保存[OfficeAppellationSavePageCall]
1.  部門・部署
    +   部署区分台帳[DepartmentCategoryPage]
        +   部署区分情報[DepartmentCategoryPageEdit]
    +   部署体系[DepartmentPage]
        +   部署項目[DepartmentReadFields]
        +   部署情報[DepartmentPageEdit]
            +   部署区分明細[DepartmentKindReadFields]
                +   部署区分割当情報[DepartmentKindEditFields]
        +   部署体系情報[DepartmentTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
1.  作業者
    +   作業者台帳[StaffPage]
        +   作業者情報[StaffPageEdit]
            +   作業者力量明細[StaffCapabilityPage]
                +   作業者力量情報[StaffCapabilityPageEdit,StaffCapabilityEditFields]
            +   作業者資格明細[StaffHeldLicensePage]
                +   作業者資格情報[StaffHeldLicensePageEdit,StaffLicenseEditFields]
1.  承認
    +   承認パターン台帳[ApprovalOperationPage]
        +   承認パターン情報[ApprovalOperationPageEdit]
            +   承認範囲明細[ApprovalScopePage]
                +   承認範囲情報[ApprovalScopePageEdit]
            +   承認者明細[ApprovalReadFields]
                +   承認権限情報[ApprovalEditFields]
##  資源
1.  力量・資格
    +   力量項目[CapabilityPage]
        +   力量情報[CapabilityPageEdit]
        +   力量の登録[CapabilityPageCreate]
        +   力量の呼称の保存[CapabilityAppellationSavePageCall]
        +   力量の文章の保存[CapabilityTextSavePageCall]
            +   力量保持作業者明細[CapableStaffPage]
                +   力量保持作業者情報[CapableStaffPageEdit]
    +   資格項目[LicensePage]
        +   資格情報[LicensePageEdit]
        +   資格の登録[LicensePageCreate]
        +   資格の呼称の保存[LicenseAppellationSavePageCall]
        +   資格の文章の保存[LicenseTextSavePageCall]
            +   資格保持者明細[LicenseHoldersPage]
                +   資格保持者情報[LicenseHoldersPageEdit]
1.  場所
    +   場所台帳[LocationPage]
        +   場所項目[LocationReadFields]
        +   場所情報[LocationPageEdit]
        +   場所体系情報[LocationTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
1.  設備
    +   設備分類台帳[EquipmentCategoryPage]
        +   設備分類情報[EquipmentCategoryPageEdit]
    +   設備台帳[EquipmentPage]
        +   設備情報[EquipmentPageEdit]
            +   設備点検運用明細[InspectionOperationPage]<!--保全の設備点検整備運用台帳と共有-->
            +   点検実績明細[InspectRecordPage]<!--保全の点検整備実施明細と共有-->
                +   点検実績情報[InspectRecordPageEdit]
1.  保全
    +   点検整備区分台帳[InspectionKindPage]
        +   点検整備区分情報[InspectionKindPageEdit]
    +   点検整備算式項目[InspectionFormulaReadFields]
        +   点検整備算式情報[InspectionFormulaEditFields]
    +   点検整備項目台帳[InspectionItemPage]
        +   点検整備項目情報[InspectionItemPageEdit]
    +   設備点検整備運用台帳[InspectionOperationPage]
        +   設備点検整備運用情報[InspectionOperationPageEdit]
            +   点検整備運用明細[InspectionEquipentPage]
                +   点検整備運用明細情報[InspectionEquipentPageEdit]
    +   設備点検整備予定台帳[InspectSchPage]
        +   設備点検整備予定情報[InspectSchPageEdit]
            +   設備点検整備予定明細[InspectSchDetailPage]
                +   設備点検整備予定明細情報[InspectSchDetailPageEdit]
                    +   点検整備実施明細[InspectRecordPage]
                        +   点検整備実施情報[InspectRecordPageEdit]
                            +   点検結果ファイル明細[InspectImpFilePage]
                                +   点検結果ファイル情報[InspectImpFilePageEdit]
##  提供
1.  品目
    +   品目区分項目[ItemKindPage,ItemKindReadFields]
        +   品目区分情報[ItemKindPageEdit]
        +   品目区分の登録[ItemKindPageCreate]
        +   品目区分の呼称の保存[ItemKindAppellationSavePageCall]
    +   品目体系[ItemPage]
        +   品目項目[ItemReadFields]
        +   品目情報[ItemPageEdit,ItemEditFields]
        +   品目体系情報[ItemTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
            +   HSコード項目[HsCodeReadFields]
                +   HSコード情報[HsCodeReadEditFields]
            +   大きさ明細[ItemSizePage]
                +   大きさ情報[ItemSizePageEdit]
            +   梱包サイズ明細[SpecMeasurementPage]
                +   梱包サイズ情報[SpecMeasurementPageEdit]
            +   品目工程計画明細[ItemOperationPage]
                +   品目工程計画情報[ItemOperationPageEdit]
        +   製造元項目[ManufacturePage]
            +   製造元情報[ManufacturePageEdit]
    +   大きさ区分台帳[ItemSizeKindPage]
        +   大きさ区分情報[ItemSizeKindPageEdit]
<!--1.  ##購買品目-->
1.  工程
    +   工程項目[TaskReadFields]
    +   工程体系[TaskPage]
        +   工程情報[TaskPageEdit]
        +   工程体系情報[TaskTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
            +   工程場所明細[TaskResourcePage]
                +   工程場所情報[TaskResourcePageEdit]
    +   工程グループ項目[TaskGroupPage]
        +   工程グループ情報[TaskGroupPageEdit]
    +   工程運用台帳[OperationPage]
        +   工程運用情報[OperationPageEdit]
        +   品目工程計画情報[ItemOperationPageEdit]<!--品目の品目工程計画情報と共有-->
##  営業
1.  配送区分
    +   配送区分項目[ShippingKindReadFields]
        +   配送区分情報[ShippingKindEditFields]
1.  顧客台帳[CustomerPage]
    +   顧客項目[StakeholderReadFields]
    +   顧客情報[CustomerPageEdit,StakeholderEditFields]
        +   担当者明細[ContactReadFields]
        +   担当者情報[ContactEditFields]
1.  受注
    +   受注台帳[OrderPage]
        +   受注情報[OrderPageEdit]
            +   受注明細[OrderDetailPage]
                +   受注明細情報[OrderDetailPageEdit]
1.  出荷
    +   利害関係者履歴項目[StakeholderHistoryReadFields]<!--出荷オーダーの利害関係者(履歴)と区分。出荷オーダー台帳・当日出荷台帳が子として使う(要件20261026_0004)-->
    +   出荷オーダー台帳[ShippingOrderPage]
        +   出荷オーダー情報[ShippingOrderPageEdit]
            +   出荷オーダー明細[ShippingOrderDetailPage]
                +   出荷オーダー明細情報[ShippingOrderDetailPageEdit]
                +   出荷実績明細[ShippingOrderDetailRecordPage]
                    +   出荷実績登録[ShippingOrderDetailRecordPageEdit]
1.  ダッシュボード<!--要件20261026_0004。件数はtotalCountと$filterで得る。合計・率は集計のビュー・プラグインが無いためDB要。doc/log/20261026_0004.md-->
    +   当日出荷台帳[ShippingTodayPage]<!--出荷オーダーより。$filterにestimatedShippingDateの範囲、区分・利害関係者(顧客、外部)を指定-->
    +   売上合計(受注より)<!--DB要: 受注明細の金額合計のビューが無い-->
    +   買付合計(発注、非計上発注より)<!--DB要: 発注・非計上発注明細の金額合計のビューが無い-->
    +   納期遵守率(出荷オーダー、工程計画、発注より)<!--DB要: 納期と実績日の比較・率のビューが無い-->
##  購買
1.  配送区分
    +   配送区分項目[ShippingKindReadFields]
        +   配送区分情報[ShippingKindEditFields]
1.  外部供給者台帳[SupplierPage]
    +   外部供給者情報[SupplierPageEdit,StakeholderEditFields]
        +   担当者明細[ContactReadFields]
        +   担当者情報[ContactEditFields]
1.  発注
    +   非計上発注台帳[UnrecognizedPage]<!--「非計上」はユーザーが選択する。テーブルは非計上発注(trans_unrecognized)と明細(trans_unrecognized_detail)-->
        +   非計上発注情報[UnrecognizedPageEdit]
            +   非計上発注明細[UnrecognizedDetailPage]
                +   非計上発注明細情報[UnrecognizedDetailPageEdit]
    +   発注台帳[PurchasePage]
        +   発注情報[PurchasePageEdit]
            +   発注明細[PurchaseDetailPage]
                +   発注明細情報[PurchaseDetailPageEdit]
                +   クレーム登録[ComplaintPageEdit]<!--異常報告と共有-->
1.  検品
    +   受入登録[PurchaseRecPageEdit]<!--作業実績の購入受入と共有-->
        +   受入明細[PurchaseRecPage]

##  生産計画
1.  資材所要量計画
    +   資材計画台帳[ResourcePlanPage]
        +   資材計画情報[ResourcePlanPageEdit]
    +   生産計画台帳[OperationsPlanPage]
        +   生産計画情報[OperationsPlanPageEdit]
            +   生産計画明細[WorkPlanPage]
                +   生産計画明細情報[WorkPlanPageEdit]
1.  充当計画
    +   引当予約台帳[ProductRezPage,PurchaseRezPage,ProductRezLedgerPage,PurchaseRezLedgerPage,InventoryReservePage]
        +   生産引当予約情報[ProductRezPageEdit]
        +   購買引当予約情報[PurchaseRezPageEdit]
1.  工程計画
    +   品目工程台帳[ItemOperationPage]<!--品目の品目工程計画明細と共有-->
        +   品目工程情報[ItemOperationPageEdit]
        +   品目工程明細[ItemOperationTaskPage]
            +   品目工程明細情報[ItemOperationTaskPageEdit]
1.  進捗遅延<!--要件20261026_0004。件数はtotalCountと$filterで得る-->
    +   進捗遅延台帳[WorkPlanDelayPage]<!--工程計画(trans_work_plan)より。$filterにcompletionAtの上限(現在)を指定-->

##  作業実績
1.  コンテナ
    +   コンテナ体系[ContainerPage]
        +   コンテナ情報[ContainerPageEdit]
        +   コンテナ体系情報[ContainerTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
1.  在庫状態
    +   棚ビジター台帳[VisiterPage]
        +   棚ビジター情報[VisiterPageEdit]
        +   搬送明細[ConveyPage]
            +   搬送登録[ConveyPageEdit]
1.  購入受入
    +   受入登録[PurchaseRecPageEdit]<!--検品の受入登録と共有-->
        +   成績書明細[PurchaseCertificationPage]
            +   成績書登録[PurchaseCertificationPageEdit]
    +   投入台帳[InventoryApplyPage]
        +   投入登録[InventoryApplyPageEdit]<!--推定: 投入=在庫の払出実施(trans_inventory_apply)。doc/log/0055 参照-->
    +   成績書台帳[CertificatePage]
        +   成績書情報[CertificatePageEdit]
1.  引当実績
    +   引当実績台帳[InventoryRequestPage]
        +   引当実績登録[InventoryRequestPageEdit]<!--推定: 引当=在庫の払出要求(trans_inventory_request)。doc/log/0055 参照-->
    +   投入台帳[InventoryApplyPage]<!--購入受入と共有-->
1.  作業実績
    +   作業実績台帳[WorkRecordPage]
    +   作業実績台帳(全件): 作業指示を必須にしない読み込み[WorkRecordLedgerPage]
    +   実績登録: 作業の開始[RegisterWorkRecordStartPageCall]<!--DB 関数 work_record_start-->
    +   実績登録: 作業の終了・受入検品[RegisterInspectionPageCall]<!--DB 関数 inspection_register-->
    +   実績登録: 生産計画[RegisterPlanPage]
    +   実績登録: 工程計画明細[RegisterWorkPlanPage]
    +   実績登録: 作業実績[RegisterWorkRecordPage]
    +   実績登録: 作業実績のロット[RegisterRecordVisiterPage]
    +   実績登録: 作業実績の不適合[RegisterRecordComplaintPage]
    +   実績登録: 取り出せるロット[RegisterLotPage]
    +   実績登録: ロットの品目[RegisterLotItemPage]
    +   実績登録: コンテナ[RegisterContainerPage]
    +   実績登録: 担当者[RegisterStaffPage]
    +   実績登録: 品目[RegisterItemPage]
    +   実績登録: 顧客[RegisterStakeholderPage]
        +   作業実績登録[WorkRecordPageEdit]
        +   成績書明細[WorkRecordCertificatePage]
            +   成績書登録[WorkRecordCertificatePageEdit]
    +   投入台帳[InventoryApplyPage]<!--購入受入と共有-->
    +   成績書台帳[CertificatePage]
        +   成績書情報[CertificatePageEdit]
##  品質管理
### 品質共通
1.  修正処置
    +   修正処置明細[DisposalPage]
        +   修正処置情報[DisposalPageEdit]
1.  再発防止
    +   再発防止明細[RecurrencePreventionPage]
        +   再発防止情報[RecurrencePreventionPageEdit]
1.  処置再発防止監視
    +   処置再発監視明細[ObserverPreventivePage,ObserverDisposalPage]
        +   処置再発監視情報[ObserverPreventivePageEdit,ObserverDisposalPageEdit]
1.  リスク
    +   リスク台帳[RiskPage]
        +   リスク情報[RiskPageEdit]
            +   未然防止明細[PreventionPage]
                +   未然防止情報[PreventionPageEdit]
                +   未然防止処置明細[PreventionDetailPage]
                    +   未然防止処置登録[PreventionDetailPageEdit]<!--0055: 上納 → 登録(「上納」は定義に無いため)-->
1.  監査標準項目
    +   監査標準項目台帳[AuditStdCheckitemPage]
        +   監査標準項目情報[AuditStdCheckitemPageEdit]
### メイン
1.  文書
    +   文書レベル台帳[DocumentTierPage]
        +   文書レベル情報[DocumentTierPageEdit]
    +   文書体系[DocumentPage]
        +   文書情報[DocumentPageEdit]
        +   文書体系情報[DocumentTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
            +   文書コンテンツ体系[DocumentContentPage]
                +   文書コンテンツ情報[DocumentContentPageEdit]
                +   文書コンテンツ体系情報[DocumentContentTreePageEdit]<!--親の付け替え(ドラッグ&ドロップ)-->
1.  レポート
    +   レポートひな形台帳[ReportForScreenPage]
        +   レポートひな形情報[ReportMasterPageEdit,ReportMasterPageCreate]
1.  異常報告
    +   異常報告台帳[ComplaintPage]
    +   異常の種類別一覧[ComplaintKindPage]<!--外部の異常・内部の異常(v_complaint_kind)-->
        +   異常報告情報[ComplaintPageEdit]
            +   異常受付明細[ComplaintReceivePage]
                +   異常受付情報[ComplaintReceivePageEdit]
            +   異常報告利害関係者明細[ComplaintStakeholderPage]
                +   異常報告利害関係者情報[ComplaintStakeholderPageEdit]
            +   異常報告ファイル明細[ComplaintFilePage]
                +   異常報告ファイル情報[ComplaintFilePageEdit]
    +   顧客クレーム台帳[ComplaintOrderPage]
        +   顧客クレーム情報[ComplaintOrderPageEdit]
            1.   取込:修正処置
            1.   取込:再発防止
            1.   取込:処置再発監視
    +   工程異常報告台帳[ComplaintProcessPage]
        +   工程異常報告情報[ComplaintProcessPageEdit]
            1.   取込:修正処置
            1.   取込:再発防止
            1.   取込:処置再発監視
    +   設備異常報告台帳[ComplaintEquipmentPage]
        +   設備異常報告情報[ComplaintEquipmentPageEdit]
            1.   取込:修正処置
            1.   取込:再発防止
            1.   取込:処置再発監視
1.  リスク
    +   受注リスク台帳[OrderRiskPage]
        +   受注リスク情報[OrderRiskPageEdit]
    +   受注明細リスク台帳[OrderDetailRiskPage]
        +   受注明細リスク情報[OrderDetailRiskPageEdit]
            1.  取込:リスク
    +   工程リスク台帳[TaskRiskPage]
        +   工程リスク情報[TaskRiskPageEdit]
            1.  取込:リスク
1.  監査
    +   監査標準台帳[AuditStdPage]
        +   監査標準情報[AuditStdPageEdit]
            1.  取込:監査標準項目
    +   監査チーム台帳[AuditTeamPage]
        +   監査チーム情報[AuditTeamPageEdit]
            +   監査員明細[AuditorPage]
                +   監査員情報[AuditorPageEdit]
    +   監査計画台帳[AuditPage]
        +   監査計画情報[AuditPageEdit]
            +   監査チーム明細[AuditTeamPage]
            +   監査参加者明細[AuditMemberPage]
                +   監査参加者情報[AuditMemberPageEdit]
##  MRP
1.  MRP実行
    +   MRP実行台帳[MrpRunPage]
        +   提案台帳[MrpSuggestionPage]
            +   提案工程明細[MrpSuggestionTaskPage]
        +   ペギング台帳[MrpPeggingPage]
        +   負荷台帳[MrpLoadPage]
        +   購買計画台帳[MrpPurchasePlanPage]
        +   マスタ不備台帳[MrpMasterIssuePage]
        +   資材計画充足台帳[ResourcePlanCoveragePage]
        +   未反映の計画変更の最上位の受注明細[MrpUnreflectedRootPage]
1.  MRPの参照部品<!--MRP の読み込みが結合に使う共通定義。画面は持たない-->
    +   MRP品目項目[MrpItemFields]
    +   MRP品目履歴項目[MrpItemHistoryFields]
    +   MRP利害関係者項目[MrpStakeholderFields]
    +   MRP利害関係者履歴項目[MrpStakeholderHistoryFields]
    +   MRP設備項目[MrpEquipmentFields]
    +   MRP外注利用可能履歴項目[MrpOutsourceAvailableHistoryFields]
    +   MRP受注明細項目[MrpOrderDetailFields]
    +   MRP非計上明細項目[MrpUnrecognizedDetailFields]
    +   MRP資材計画項目[MrpResourcePlanFields]
    +   MRP生産計画項目[MrpOperationsPlanFields]
    +   MRP発注明細項目[MrpPurchaseDetailFields]
##  補助マスタ
1.  品目の補助
    +   品目仕入先台帳[ItemSupplierPage]
        +   品目仕入先情報[ItemSupplierPageEdit]
    +   品目工程外注単価台帳[ItemTaskCostPage]
        +   品目工程外注単価情報[ItemTaskCostPageEdit]
    +   部品表台帳[BomPage]
        +   部品表情報[BomPageEdit]
1.  工程の利用可能設備・外注
    +   工程設備利用可能台帳[TaskEquipmentAvailablePage]
        +   工程設備利用可能情報[TaskEquipmentAvailablePageEdit]
    +   工程外注利用可能台帳[TaskOutsourceAvailablePage]
        +   工程外注利用可能情報[TaskOutsourceAvailablePageEdit]
1.  稼働カレンダー
    +   稼働カレンダー台帳[WorkCalendarPage]
        +   稼働カレンダー情報[WorkCalendarPageEdit]
##  ダッシュボード
1.  集計(DBのビュー v_*。結合を持たない列だけを読む)
    +   従業員数台帳[StaffCountPage]
    +   売り上げ実績台帳[SalesRecordPage]
    +   出荷予定受注実績状況台帳[ShippingOrderStatusPage]
    +   出荷納期遵守状況台帳[ShippingDeliveryCompliancePage]
    +   発注金額合計台帳[PurchaseAmountPage]
    +   発注納期遵守状況台帳[PurchaseDeliveryCompliancePage]
    +   点検整備実施状況台帳[InspectionStatusPage]
    +   棚在庫状況台帳[ShelfInventoryStatusPage]
    +   生産計画納期遵守状況台帳[WorkPlanDeliveryCompliancePage]
    +   品目別現在庫台帳[ItemOnHandPage]
    +   棚ビジター品目台帳[MrpVisiterItemPage]
2.  棚ビジターの台帳(ロット。数量は棚ビジターだけが持つ)
    +   払出候補台帳[VisiterIssuablePage]
    +   仮止め異常未登録台帳[VisiterHoldWithoutComplaintPage]
    +   帳簿不備台帳[VisiterLedgerIssuePage]
    +   伝票数量不一致台帳[VisiterOriginCheckPage]
    +   異常登録漏れ台帳[ComplaintTargetVisiterPage]
    +   異常対象台帳[ComplaintTargetPage]
    +   棚ビジター払出登録[VisiterIssuePageCall]
    +   棚ビジター移動登録[VisiterMovePageCall]    +   棚ビジター棚卸し登録[VisiterAdjustPageCall]
    +   棚ビジター棚卸し登録[VisiterAdjustPageCall]
##  バーコード実績登録
### 照会(symbol で対象を引く。読み込み専用)
1.  照会
    +   作業指示照会台帳[ScanWorkPlanPage]
    +   作業実績照会台帳[ScanWorkRecordPage]
    +   コンテナ照会台帳[ScanContainerPage]
    +   コンテナの子の照会台帳[ScanContainerChildPage]
    +   棚ビジター照会台帳[ScanVisiterPage]
    +   発注明細照会台帳[ScanPurchaseDetailPage]
    +   受入照会台帳[ScanPurchaseRecPage]
    +   外注の受入のスキップ警告照会台帳[ScanPurchaseSkipPage]
    +   品目照会台帳[ScanItemPage]
    +   担当者照会台帳[ScanStaffPage]
    +   棚の中身照会台帳[ScanContentsPage]
    +   ロットの品目照会台帳[ScanLotItemPage]
    +   設備照会台帳[ScanEquipmentPage]
1.  設備点検の照会
    +   点検予定照会台帳[ScanInspectSchPage]
    +   点検予定明細照会台帳[ScanInspectSchDetailPage]
    +   点検結果照会台帳[ScanInspectRecordPage]
    +   点検項目照会台帳[ScanInspectionPage]
    +   点検式照会台帳[ScanInspectionFormulaPage]
    +   担当者履歴照会台帳[ScanStaffHistoryPage]<!--登録前に最新の履歴IDを読む-->
    +   場所履歴照会台帳[ScanLocationHistoryPage]<!--登録前に最新の履歴IDを読む-->
### 登録(追加のみ)
1.  作業実績・入出庫
    +   作業実績登録[WorkRecordPageCreate]
    +   作業実績棚ビジター登録[WorkRecordVisiterPageCreate]<!--入庫はプラス、出庫(払出)はマイナスの数量-->
    +   棚ビジター登録[VisiterPageCreate]
    +   搬送登録[ConveyPageCreate]
1.  受入
    +   受入登録[PurchaseRecPageCreate]
    +   受入棚ビジター登録[PurchaseRecVisiterPageCreate]
1.  異常(不合格)
    +   異常入出庫ビジター台帳[ComplaintVisiterPage]<!--release_at が空の行は解除されていない異常。棚ビジターの払出可否の判定に使う-->
        +   異常入出庫ビジター情報[ComplaintVisiterPageEdit]<!--払出許可(release_at・許可担当者)の更新-->
    +   異常表題登録[ComplaintLabelPageCreate]
    +   異常表題値登録[ComplaintLabelValuePageCreate]
    +   異常詳細登録[ComplaintTextPageCreate]
    +   異常詳細値登録[ComplaintTextValuePageCreate]
    +   異常報告登録[ComplaintPageCreate]
    +   異常入出庫ビジター登録[ComplaintVisiterPageCreate]
    +   作業異常登録[ComplaintWorkPageCreate]
    +   受入異常登録[ComplaintPurchaseRecPageCreate]
1.  設備点検
    +   点検結果登録[InspectRecordPageCreate]
##  アクセス管理
1.  アクセスパス(ページ。パスがページ遷移の有効・無効を決める)
    +   アクセスパス台帳[AccessPathPage]
        +   アクセスパス情報[AccessPathPageEdit]
    +   アクセスパス登録[AccessPathPageCreate]<!--名前(呼称)を先に登録する-->
    +   アプリ台帳[AppPage]<!--このアプリの info_app は固定の1件(名前で引く)-->
1.  呼称の登録(部品)
    +   言語コード台帳[LanguageCodePage]
    +   辞書登録[DictionaryPageCreate]
    +   辞書値登録[DictionaryValuePageCreate]
    +   呼称登録[AppellationPageCreate]
1.  部署のアクセスパス
    +   部署アクセスパス台帳[DepartmentAccessPathPage]
        +   部署アクセスパス情報[DepartmentAccessPathPageEdit]
    +   部署アクセスパス登録[DepartmentAccessPathPageCreate]
1.  担当者のアクセスパス許可
    +   担当者アクセスパス許可台帳[StaffAccessPermissionPage]
        +   担当者アクセスパス許可情報[StaffAccessPermissionPageEdit]
    +   担当者アクセスパス許可登録[StaffAccessPermissionPageCreate]
1.  担当者の実効アクセスパス(DBのビュー v_staff_effective_access_path)
    +   担当者実効アクセスパス台帳[StaffEffectiveAccessPathPage]

1.  2026-11 追加分(受注・発注まわりの計画変更・精算・返品・支給・操作の DB 関数、書き込み用の登録(Create)など。モデルパッケージの YAML ごと)
    1.  organization_model/staff_icon.yaml
        +   StaffIcon 台帳[StaffIconPage]
        +   StaffIcon 情報[StaffIconPageEdit]
        +   StaffIconAppellation 登録・更新(共通関数)[StaffIconAppellationSavePageCall]
        +   OrganizationFileBody 項目[OrganizationFileBodyFields]<!--ファイル(trans_file)の名前・種類-->
    1.  organization_model/staff.yaml
        +   StaffHistoryLatest 台帳[StaffHistoryLatestPage]<!--更新者の履歴IDに使う。担当者の最新の履歴IDを読む-->
    1.  plan_change_model/plan_change.yaml
        +   PlanChange 台帳[PlanChangePage]
        +   PlanChangeUnreflected 台帳[PlanChangeUnreflectedPage]
        +   PlanChange 情報[PlanChangePageEdit]
        +   PlanChangeItem 項目[PlanChangeItemFields]<!--計画変更の品目(コードと名称だけ)-->
        +   PlanChangeOrderDetail 項目[PlanChangeOrderDetailFields]<!--受注明細(記号だけ)-->
        +   CancelOpenItem 台帳[CancelOpenItemPage]<!--未処置一覧(キャンセル・停止・打ち切りのあと)-->
        +   PlanChangeSettlementKind 台帳[PlanChangeSettlementKindPage]<!--引き渡しの精算の選択肢-->
        +   InventoryRequestRelease 登録[PlanChangeInventoryRequestReleasePageCall]
        +   InventoryRequestHold 登録[PlanChangeInventoryRequestHoldPageCall]
        +   LotRelease 登録[PlanChangeLotReleasePageCall]
        +   LotHold 登録[PlanChangeLotHoldPageCall]
        +   LotScrap 登録[PlanChangeLotScrapPageCall]
        +   LotDeliver 登録[PlanChangeLotDeliverPageCall]<!--精算(区分・金額・受注明細)も同じトランザクションで登録できる-->
        +   ShippingOrderDetailCancel 登録[PlanChangeShippingOrderDetailCancelPageCall]
        +   PurchaseDetailCancel 登録[PlanChangePurchaseDetailCancelPageCall]
        +   PurchaseDetailChange 登録[PlanChangePurchaseDetailChangePageCall]
        +   OrderDetailChange 登録[PlanChangeOrderDetailChangePageCall]
    1.  production_plan_model/order_detail_planning.yaml
        +   OrderDetailPlanning 台帳[OrderDetailPlanningPage]<!--受注明細の計画状況(未計画かどうか)-->
    1.  quality_document_model/document.yaml
        +   QualityDocumentFileBody 項目[QualityDocumentFileBodyFields]<!--ファイル(trans_file)の名前・種類-->
    1.  quality_model/complaint.yaml
        +   ComplaintFileBody 項目[ComplaintFileBodyFields]<!--ファイル(trans_file)の名前・種類-->
    1.  resource_model/equipment_tag.yaml
        +   EquipmentTag 台帳[EquipmentTagPage]
        +   EquipmentTag 情報[EquipmentTagPageEdit]
        +   EquipmentTagAppellation 登録・更新(共通関数)[EquipmentTagAppellationSavePageCall]
        +   ResourceFileBody 項目[ResourceFileBodyFields]<!--ファイル(trans_file)の名前・種類-->
    1.  resource_model/maintenance.yaml
        +   InspectionFile 情報[InspectionFilePageEdit]
        +   InspectionFileLabel 登録・更新(共通関数)[InspectionFileLabelSavePageCall]
    1.  production_plan_model/plan.yaml
        +   OperationsPlanSetStop 登録[OperationsPlanSetStopPageCall]
        +   OperationsPlanDiscontinue 登録[OperationsPlanDiscontinuePageCall]
        +   ResourcePlan 登録[ResourcePlanPageCreate]
        +   OperationsPlan 登録[OperationsPlanPageCreate]
    1.  purchasing_model/balance.yaml
        +   PurchaseDetailBalance 台帳[PurchaseDetailBalancePage]
        +   PurchaseDetailCancel 登録[PurchaseDetailCancelPageCall]
        +   PurchaseDetailSetStop 登録[PurchaseDetailSetStopPageCall]
        +   PurchaseDetailChange 登録[PurchaseDetailChangePageCall]
    1.  purchasing_model/purchase.yaml
        +   Purchase 登録[PurchasePageCreate]
        +   PurchaseDetailLedger 台帳[PurchaseDetailLedgerPage]
        +   PurchaseDetail 登録[PurchaseDetailPageCreate]
    1.  quality_model/complaint_target.yaml
        +   ComplaintSupply 台帳[ComplaintSupplyPage]
        +   ComplaintSupply 登録[ComplaintSupplyPageCreate]
        +   ComplaintSupply 情報[ComplaintSupplyPageEdit]
    1.  return_model/return.yaml
        +   Return 台帳[ReturnPage]
        +   ReturnDetail 台帳[ReturnDetailPage]
        +   ReturnVisiter 台帳[ReturnVisiterPage]
        +   ReturnHistory 台帳[ReturnHistoryPage]
        +   Return 情報[ReturnPageEdit]
        +   ReturnDetail 情報[ReturnDetailPageEdit]
        +   ReturnVisiter 情報[ReturnVisiterPageEdit]
        +   ReturnRegister 登録[ReturnRegisterPageCall]
        +   ReturnOrderDetail 文脈[ReturnOrderDetailContextPage]
        +   ReturnOrder 文脈[ReturnOrderContextPage]
        +   ReturnPurchaseDetail 文脈[ReturnPurchaseDetailContextPage]
        +   ReturnPurchase 文脈[ReturnPurchaseContextPage]
    1.  sales_model/balance.yaml
        +   OrderDetailBalance 台帳[OrderDetailBalancePage]
        +   OrderDetailSettlement 台帳[OrderDetailSettlementPage]
        +   OrderDetailSettlement 情報[OrderDetailSettlementPageEdit]
        +   OrderDetailCancel 登録[OrderDetailCancelPageCall]
        +   OrderDetailSetStop 登録[OrderDetailSetStopPageCall]
        +   OrderDetailChange 登録[OrderDetailChangePageCall]
        +   OrderDetailSettle 登録[OrderDetailSettlePageCall]
    1.  sales_model/order.yaml
        +   Order 登録[OrderPageCreate]
        +   OrderDetailLedger 台帳[OrderDetailLedgerPage]
        +   OrderDetail 登録[OrderDetailPageCreate]
    1.  sales_model/shipping_order.yaml
        +   ShippingOrder 登録[ShippingOrderPageCreate]
        +   ShippingOrderDetail 登録[ShippingOrderDetailPageCreate]
        +   ShippingRecordRegister 登録[ShippingRecordRegisterPageCall]
    1.  shared_master_model/stakeholder_page.yaml
        +   Stakeholder 台帳[StakeholderPage]
        +   Stakeholder 情報[StakeholderPageEdit]
        +   Stakeholder 登録[StakeholderPageCreate]
        +   StakeholderAppellation 登録・更新(共通関数)[StakeholderAppellationSavePageCall]
    1.  supply_model/supply.yaml
        +   Supply 台帳[SupplyPage]
        +   SupplyDetail 台帳[SupplyDetailPage]
        +   SupplyVisiter 台帳[SupplyVisiterPage]
        +   SupplyDetailBalance 台帳[SupplyDetailBalancePage]
        +   SupplyLot 台帳[SupplyLotPage]
        +   Supply 情報[SupplyPageEdit]
        +   SupplyDetail 情報[SupplyDetailPageEdit]
        +   SupplyVisiter 情報[SupplyVisiterPageEdit]
        +   SupplyRegister 登録[SupplyRegisterPageCall]
        +   SupplyReceive 登録[SupplyReceivePageCall]
        +   SupplyReceiveHold 登録[SupplyReceiveHoldPageCall]
        +   SupplyInspect 登録[SupplyInspectPageCall]
        +   SupplyInspectable 台帳[SupplyInspectablePage]
        +   SupplyOrderDetail 文脈[SupplyOrderDetailContextPage]
        +   SupplyOrder 文脈[SupplyOrderContextPage]
        +   SupplyPurchaseDetail 文脈[SupplyPurchaseDetailContextPage]
        +   SupplyPurchase 文脈[SupplyPurchaseContextPage]
    1.  system_model/unit.yaml
        +   Unit 台帳[UnitPage]
        +   Unit 情報[UnitPageEdit]
        +   Unit 登録[UnitPageCreate]
        +   UnitAppellation 登録・更新(共通関数)[UnitAppellationSavePageCall]
        +   UnitText 登録・更新(共通関数)[UnitTextSavePageCall]
    1.  document_approval_model/document_approval.yaml
        +   DocumentPublication 台帳[DocumentPublicationPage]<!--公開の判定(v_document_publication)-->
        +   DocumentApprovalStamp 台帳[DocumentApprovalStampPage]<!--承認の段ごとの状態(v_document_approval_stamp)-->
        +   DocumentApprovalContent 台帳[DocumentApprovalContentPage]<!--閲覧用のコンテンツ(v_document_content)-->
        +   DocumentApprove 登録[DocumentApprovePageCall]<!--承認・却下(DB 関数 document_approve)-->
        +   AppSettings 台帳[AppSettingsPage]<!--アプリの設定(info_app.settings)-->
        +   AppSettings 情報[AppSettingsPageEdit]<!--管理者の画面だけ-->
        +   ApprovalPatternStyle 台帳[ApprovalPatternStylePage]<!--承認パターンごとのスタンプの様式-->
        +   ApprovalPatternStyle 情報[ApprovalPatternStylePageEdit]<!--管理者の画面だけ-->
        +   DocumentApprovalStaff 項目[DocumentApprovalStaffFields]<!--承認者の名前-->
        +   DocumentApprovalStep 項目[DocumentApprovalStepFields]<!--承認の段の名称-->
    1.  work_record_model/owner.yaml
        +   VisiterOwner 台帳[VisiterOwnerPage]
        +   ExternalProperty 台帳[ExternalPropertyPage]
        +   VisiterOwnerRebuild 登録[VisiterOwnerRebuildPageCall]<!--管理者だけ。所有者の決め直し-->
        +   WorkRecordFileBody 項目[WorkRecordFileBodyFields]<!--ファイル(trans_file)の名前・種類-->
    1.  manual_model/manual.yaml
        +   ManualTier 台帳[ManualTierPage]<!--文書の階層(ルート)-->
        +   ManualDocument 台帳[ManualDocumentPage]<!--マニュアルのルートの文書(mstr_document)-->
        +   ManualContent 台帳[ManualContentPage]<!--ページ(mstr_document_content)-->
        +   ManualTextValue 台帳[ManualTextValuePage]<!--本文(共有テキストの値)-->
        +   ManualTextHistory 台帳[ManualTextHistoryPage]<!--本文の履歴-->
        +   ManualLanguage 台帳[ManualLanguagePage]<!--言語コード-->
        +   ManualPublication 台帳[ManualPublicationPage]<!--公開の判定(v_document_publication)-->
        +   ManualApprovalStamp 台帳[ManualApprovalStampPage]<!--承認の段ごとの状態-->
        +   ManualApprovalStyle 台帳[ManualApprovalStylePage]<!--承認パターンごとのスタンプの様式-->
        +   ManualAppellation 登録・更新(共通関数)[ManualAppellationSavePageCall]
        +   ManualText 登録・更新(共通関数)[ManualTextSavePageCall]
        +   ManualDocument 登録[ManualDocumentPageCreate]
        +   ManualDocumentTree 登録[ManualDocumentTreePageCreate]
        +   ManualContent 登録[ManualContentPageCreate]
        +   ManualContentTree 登録[ManualContentTreePageCreate]
    1.  document_approval_model/approval_pending.yaml
        +   ApprovalPending 台帳[ApprovalPendingPage]<!--承認待ち(v_approval_pending)-->
        +   ApprovalApproveMany 登録[ApprovalApproveManyPageCall]<!--一括承認(DB 関数 approval_approve_many)-->
    1.  organization_model/approval_defaults.yaml
        +   ApprovalDefaults 台帳[ApprovalDefaultsPage]<!--標準の承認パターン(info_app の対象ごとの列)-->
        +   ApprovalDefaults 情報[ApprovalDefaultsPageEdit]
        +   ApprovalPatternOption 台帳[ApprovalPatternOptionPage]<!--選択肢の承認パターン-->
        +   ApprovalDefaultsLanguage 台帳[ApprovalDefaultsLanguagePage]<!--言語コード-->
    1.  organization_model/approval_pattern.yaml
        +   ApprovalPatternLedger 台帳[ApprovalPatternLedgerPage]
        +   ApprovalPatternLedger 情報[ApprovalPatternLedgerPageEdit]
        +   ApprovalPatternLedger 登録[ApprovalPatternLedgerPageCreate]
        +   ApprovalPatternAppellation 登録・更新(共通関数)[ApprovalPatternAppellationSavePageCall]
        +   ApprovalStepApproval 項目[ApprovalStepApprovalRead]<!--承認の段(承認)-->
        +   ApprovalStep 明細[ApprovalStepPage]<!--承認の段(承認パターン明細 + 承認)-->
        +   ApprovalStepApproval 情報[ApprovalStepApprovalPageEdit]
        +   ApprovalStepApproval 登録[ApprovalStepApprovalPageCreate]
        +   ApprovalStepDetail 情報[ApprovalStepDetailPageEdit]
        +   ApprovalStepDetail 登録[ApprovalStepDetailPageCreate]
        +   ApprovalStepDepartmentOption 台帳[ApprovalStepDepartmentOptionPage]<!--選択肢(部署)-->
        +   ApprovalStepPositionOption 台帳[ApprovalStepPositionOptionPage]<!--選択肢(役職)-->
    1.  quality_document_model/document_content_body.yaml
        +   DocumentContentBody 台帳[DocumentContentBodyPage]<!--文書コンテンツの本文-->
        +   DocumentContentText 登録・更新(共通関数)[DocumentContentTextSavePageCall]
    1.  quality_model/audit_execution.yaml
        +   AuditFullText 項目[AuditFullTextReadFields]<!--文章の全文(所見・結論)-->
        +   AuditDetail 台帳[AuditDetailPage]<!--監査実施詳細-->
        +   AuditDetail 情報[AuditDetailPageEdit]
        +   AuditDetail 登録[AuditDetailPageCreate]
        +   AuditItem 台帳[AuditItemPage]<!--監査実施詳細項目-->
        +   AuditItem 情報[AuditItemPageEdit]
        +   AuditItem 登録[AuditItemPageCreate]
        +   AuditComplaintLink 登録[AuditComplaintLinkPageCreate]<!--監査の異常(つなぎ)-->
        +   AuditComplaintLink 情報[AuditComplaintLinkPageEdit]
        +   AuditText 登録・更新(共通関数)[AuditTextSavePageCall]
        +   AuditLabel 登録・更新(共通関数)[AuditLabelSavePageCall]
        +   AuditAssignment 台帳[AuditAssignmentPage]<!--監査の割り当て(v_audit_assignment)-->
        +   AuditDetailStart 登録[AuditDetailStartPageCall]<!--DB 関数 audit_detail_start-->
        +   AuditDetailFinish 登録[AuditDetailFinishPageCall]<!--DB 関数 audit_detail_finish-->
        +   AuditComplaintRegister 登録[AuditComplaintRegisterPageCall]<!--DB 関数 audit_complaint_register-->
        +   AuditNotice 登録[AuditNoticePageCall]<!--DB の STABLE の関数 audit_notice(Query。読み取り)-->
        +   AuditPlanStdOption 台帳[AuditPlanStdOptionPage]<!--選択肢(監査標準)-->
        +   AuditPlanStaffOption 台帳[AuditPlanStaffOptionPage]<!--選択肢(担当者)-->
    1.  organization_model/approval_pattern.yaml(アクセスパスの承認・承認の範囲)
        +   AccessPathApprovalLedger 台帳[AccessPathApprovalLedgerPage]<!--アクセスパスの承認-->
        +   AccessPathApprovalLedger 情報[AccessPathApprovalLedgerPageEdit]
        +   AccessPathApprovalLedger 登録[AccessPathApprovalLedgerPageCreate]
        +   ApprovalScopeLedger 台帳[ApprovalScopeLedgerPage]<!--承認の範囲(承認パターンごと)-->
        +   ApprovalScopeLedger 情報[ApprovalScopeLedgerPageEdit]
        +   ApprovalScopeLedger 登録[ApprovalScopeLedgerPageCreate]
    1.  organization_model/staff.yaml(作業者の登録・更新)
        +   StaffLedger 情報[StaffLedgerPageEdit]
        +   StaffLedger 登録[StaffLedgerPageCreate]
    1.  quality_model/audit_execution.yaml(監査標準の登録・更新)
        +   AuditStdLedger 情報[AuditStdLedgerPageEdit]
        +   AuditStdLedger 登録[AuditStdLedgerPageCreate]
        +   AuditStdAppellation 登録・更新(共通関数)[AuditStdAppellationSavePageCall]
        +   AuditStdText 登録・更新(共通関数)[AuditStdTextSavePageCall]
        +   AuditPlanRegister 登録[AuditPlanRegisterPageCall]<!--DB 関数 audit_plan_register-->
        +   AuditCheckitemLedger 台帳[AuditCheckitemLedgerPage]<!--監査標準の項目(判定の式つき)-->
        +   AuditCheckitemLedger 情報[AuditCheckitemLedgerPageEdit]
        +   AuditCheckitemLedger 登録[AuditCheckitemLedgerPageCreate]
1.  2026-12 追加分(page.md に未記載だったモデルの定義。モデルパッケージの YAML ごと)
    1.  announcement_model/announcement.yaml
        +   Announcement 台帳[AnnouncementPage]
        +   AnnouncementMarkRead 登録[AnnouncementMarkReadPageCall]
    1.  barcode_entry_model/scan.yaml
        +   ScanReplacedWorkPlan 台帳[ScanReplacedWorkPlanPage]
    1.  cost_model/cost.yaml
        +   CostItemUnit 台帳[CostItemUnitPage]
        +   CostItemValuation 台帳[CostItemValuationPage]
        +   CostVisiterValuation 台帳[CostVisiterValuationPage]
        +   CostWorkRecord 台帳[CostWorkRecordPage]
    1.  document_approval_model/document_approval.yaml
        +   DocumentRequestApproval 登録[DocumentRequestApprovalPageCall]
    1.  item_model/item_provision.yaml
        +   ItemProvision 台帳[ItemProvisionPage]
        +   ItemProvision 情報[ItemProvisionPageEdit]
        +   ItemProvision 登録[ItemProvisionPageCreate]
    1.  item_model/item_supplier.yaml
        +   ItemSupplier 登録[ItemSupplierPageCreate]
    1.  item_model/item_supplier_cost.yaml
        +   ItemSupplierCost 台帳[ItemSupplierCostPage]
    1.  manual_model/manual.yaml
        +   ManualRequestApproval 登録[ManualRequestApprovalPageCall]
    1.  plan_change_model/change_reason.yaml
        +   ChangeReason 台帳[ChangeReasonPage]
    1.  plan_change_model/plan_change.yaml
        +   PlanChangeOrderDetailCancel 登録[PlanChangeOrderDetailCancelPageCall]
        +   PlanChangeOrderDetailSetStop 登録[PlanChangeOrderDetailSetStopPageCall]
        +   PlanChangePurchaseDetailSetStop 登録[PlanChangePurchaseDetailSetStopPageCall]
        +   PlanChangeOperationsPlanSetStop 登録[PlanChangeOperationsPlanSetStopPageCall]
        +   PlanChangeOperationsPlanDiscontinue 登録[PlanChangeOperationsPlanDiscontinuePageCall]
    1.  production_plan_model/operations_plan_unreserved.yaml
        +   OperationsPlanUnreserved 台帳[OperationsPlanUnreservedPage]
    1.  production_plan_model/plan.yaml
        +   WorkPlanReorder 登録[WorkPlanReorderPageCall]
        +   WorkPlanReplace 登録[WorkPlanReplacePageCall]
        +   WorkPlanAdd 登録[WorkPlanAddPageCall]
        +   ProductionOrderRegister 登録[ProductionOrderRegisterPageCall]
    1.  purchasing_model/purchase.yaml
        +   PurchaseRecLedger 台帳[PurchaseRecLedgerPage]
        +   PurchaseRecVisiterLedger 台帳[PurchaseRecVisiterLedgerPage]
        +   PurchaseRecCertification 台帳[PurchaseRecCertificationPage]
        +   PurchaseRecCertification 情報[PurchaseRecCertificationPageEdit]
        +   PurchaseRecCertification 登録[PurchaseRecCertificationPageCreate]
    1.  purchasing_model/purchase_amount_series.yaml
        +   PurchaseDetailAmountGraph 台帳[PurchaseDetailAmountGraphPage]
    1.  purchasing_model/purchase_detail_unreserved.yaml
        +   PurchaseDetailUnreserved 台帳[PurchaseDetailUnreservedPage]
    1.  purchasing_model/purchase_rec_amount.yaml
        +   PurchaseRecAmountGraph 台帳[PurchaseRecAmountGraphPage]
    1.  purchasing_model/unrecognized.yaml
        +   Unrecognized 登録[UnrecognizedPageCreate]
        +   UnrecognizedDetail 登録[UnrecognizedDetailPageCreate]
    1.  quality_model/complaint.yaml
        +   ComplaintRegister 登録[ComplaintRegisterPageCall]
        +   ComplaintEquipment 登録[ComplaintEquipmentPageCreate]
        +   ComplaintProcess 登録[ComplaintProcessPageCreate]
        +   ComplaintKindPurchaseRec 登録[ComplaintKindPurchaseRecPageCreate]
        +   ComplaintKindWork 登録[ComplaintKindWorkPageCreate]
        +   ComplaintOrder 登録[ComplaintOrderPageCreate]
        +   ComplaintStakeholder 登録[ComplaintStakeholderPageCreate]
        +   ComplaintList 台帳[ComplaintListPage]
        +   ComplaintWorkRecordLookup 台帳[ComplaintWorkRecordLookupPage]
        +   ComplaintVisiterLookup 台帳[ComplaintVisiterLookupPage]
    1.  quality_model/complaint_graph.yaml
        +   ComplaintKindCost 台帳[ComplaintKindCostPage]
        +   ComplaintRateItem 台帳[ComplaintRateItemPage]
    1.  quality_model/rate_series.yaml
        +   WorkPlanEfficiency 台帳[WorkPlanEfficiencyPage]
        +   ComplaintRateSeries 台帳[ComplaintRateSeriesPage]
    1.  report_model/report.yaml
        +   ReportForScreen 台帳[ReportForScreenPage]
        +   ReportSetDefault 登録[ReportSetDefaultPageCall]
        +   ReportMaster 登録[ReportMasterPageCreate]
        +   ReportMaster 情報[ReportMasterPageEdit]
        +   ReportMasterAppellationSave 登録[ReportMasterAppellationSavePageCall]
    1.  resource_model/equipment.yaml
        +   EnvelopeMeasurement 項目[EnvelopeMeasurementReadFields]
        +   EquipmentEnvelope 項目[EquipmentEnvelopeReadFields]
    1.  resource_model/equipment_lent.yaml
        +   EquipmentLent 台帳[EquipmentLentPage]
        +   EquipmentLent 情報[EquipmentLentPageEdit]
        +   EquipmentLent 登録[EquipmentLentPageCreate]
    1.  resource_model/equipment_provision.yaml
        +   EquipmentProvision 台帳[EquipmentProvisionPage]
        +   EquipmentProvision 情報[EquipmentProvisionPageEdit]
        +   EquipmentProvision 登録[EquipmentProvisionPageCreate]
    1.  resource_model/inspection_report.yaml
        +   InspectionReport 台帳[InspectionReportPage]
        +   InspectionReport 情報[InspectionReportPageEdit]
        +   InspectionReport 登録[InspectionReportPageCreate]
    1.  resource_model/maintenance.yaml
        +   InspectSchEquipmentHistory 項目[InspectSchEquipmentHistoryFields]
    1.  return_model/return_kind.yaml
        +   ReturnKind 台帳[ReturnKindPage]
    1.  sales_model/order_amount.yaml
        +   OrderAmountGraph 台帳[OrderAmountGraphPage]
    1.  sales_model/shipping_amount.yaml
        +   ShippingAmountGraph 台帳[ShippingAmountGraphPage]
        +   ShippingRecordLedger 台帳[ShippingRecordLedgerPage]
    1.  shared_master_model/stakeholder.yaml
        +   StakeholderContactSummary 項目[StakeholderContactSummaryFields]
    1.  shared_master_model/stakeholder_page.yaml
        +   StakeholderContactSummary 台帳[StakeholderContactSummaryPage]
    1.  shared_master_model/stakeholder_provision.yaml
        +   StakeholderProvision 台帳[StakeholderProvisionPage]
        +   StakeholderProvision 情報[StakeholderProvisionPageEdit]
        +   StakeholderProvision 登録[StakeholderProvisionPageCreate]
    1.  system_model/currency.yaml
        +   Currency 台帳[CurrencyPage]
        +   Currency 情報[CurrencyPageEdit]
        +   Currency 登録[CurrencyPageCreate]
        +   CurrencyAppellationSave 登録[CurrencyAppellationSavePageCall]
        +   CurrencyRateLatest 台帳[CurrencyRateLatestPage]
        +   CurrencyRate 台帳[CurrencyRatePage]
        +   CurrencyRate 登録[CurrencyRatePageCreate]
        +   CurrencyRate 情報[CurrencyRatePageEdit]
    1.  work_record_model/stock_status.yaml
        +   StockStatus 台帳[StockStatusPage]
    1.  work_record_model/visiter.yaml
        +   WorkRecordPick 台帳[WorkRecordPickPage]
        +   LotPick 台帳[LotPickPage]
    1.  simulation_model/simulation.yaml
        +   SimulationSnapshot 登録[SimulationSnapshotPageCall]<!--条件の取り出し(DB 関数 simulation_snapshot。読み取り専用の Query)-->
        +   SimMrpPreview 登録[SimMrpPreviewPageCall]<!--MRP の事前検証(DB 関数 sim_mrp_preview。巻き戻す)-->
        +   SimSave 登録[SimSavePageCall]<!--結果の保存(DB 関数 sim_save)-->
        +   SimRun 台帳[SimRunPage]<!--保存した実行(履歴)-->
        +   SimRunDetail 台帳[SimRunDetailPage]<!--実行の条件・結果(JSON)-->
        +   SimCandidate 台帳[SimCandidatePage]<!--実行に使った候補の注文-->
        +   SimMrpResult 台帳[SimMrpResultPage]<!--MRP の事前検証の結果-->
        +   SimulationSettings 台帳[SimulationSettingsPage]<!--シミュレーションの設定(info_app.settings の simulation の節)-->
        +   SimulationSettings 情報[SimulationSettingsPageEdit]<!--管理者の画面だけ-->
        +   SimulationCustomer 台帳[SimulationCustomerPage]<!--顧客の名称(選択と表示)-->
    1.  simulation_model/quotation.yaml
        +   QuotationRegister 登録[QuotationRegisterPageCall]<!--見積の登録(DB 関数 quotation_register)-->
        +   QuotationToOrder 登録[QuotationToOrderPageCall]<!--見積 → 受注(DB 関数 quotation_to_order)-->
        +   Quotation 台帳[QuotationPage]
        +   QuotationDetail 台帳[QuotationDetailPage]
        +   QuotationLost 情報[QuotationLostPageEdit]<!--失注・取り下げの印(lost だけ)-->
