import 'package:access_control/access_control.dart';
import 'package:announcement/announcement.dart';
import 'package:cost/cost.dart';
import 'package:app_core/app_core.dart';
import 'package:approval/approval.dart';
import 'package:auth_files/auth_files.dart';
import 'package:backstage/backstage.dart';
import 'package:document_settings/document_settings.dart';
import 'package:barcode_entry/barcode_entry.dart';
import 'package:item/item.dart';
import 'package:manual/manual.dart';
import 'package:maintenance/maintenance.dart';
import 'package:organization/organization.dart';
import 'package:plan_change/plan_change.dart';
import 'package:trade_return/trade_return.dart';
import 'package:trade_shipping/trade_shipping.dart';
import 'package:lot_picker/lot_picker.dart';
import 'package:trade_supply/trade_supply.dart';
import 'package:production_plan/production_plan.dart';
import 'package:production_process/production_process.dart';
import 'package:purchasing/purchasing.dart';
import 'package:quality/quality.dart';
import 'package:quality_common/quality_common.dart';
import 'package:quality_document/quality_document.dart';
import 'package:report/report.dart';
import 'package:simulation/simulation.dart';
import 'package:resource/resource.dart';
import 'package:sales/sales.dart';
import 'package:shared_master/shared_master.dart';
import 'package:system/system.dart';
import 'package:user_profile/user_profile.dart';
import 'package:work_record/work_record.dart';

import '../../imports.dart';

///アプリに組み込む機能(ライブラリ)の一覧。並び順がサイドバーのグループの並び順になる。
///アプリの枠(ShellRoute)の外に置く機能。サイドバーに項目を出さず、ルーターの枠の外へ追加する。
///メンテナンス中のページは、枠(サイドバー・タイトルバー)を持たず、ほかのページへリンクしない。
const List<FeatureModule> standaloneFeatureModules = [
  MaintenanceModule(),
  // 裏設定(枠の外。ログインページの特定の入口からだけ入れる)
  BackstageModule(),
  // ログイン前の画面(ログイン・登録申請・再設定・コード入力)
  AuthFilesModule(includeFramed: false),
];

///アプリに組み込む機能(ライブラリ)の一覧。並び順がサイドバーのグループの並び順になる。
const List<FeatureModule> featureModules = [
  AppCoreModule(),
  OrganizationModule(),
  ItemModule(),
  ResourceModule(),
  SalesModule(),
  PurchasingModule(),
  ProductionPlanModule(),
  PlanChangeModule(),
  // 返品(受注明細・発注明細の行の操作「返品」。アプリから外すと、操作は出なくなる)
  TradeReturnModule(),
    TradeShippingModule(),
  // 支給(受注明細・発注明細の行の操作「支給」。アプリから外すと、操作は出なくなる)
  TradeSupplyModule(),
  LotPickerModule(),
  // 原価(読み取り専用。メニューは品目・作業実績のグループに並ぶ)
  CostModule(),
  ProductionProcessModule(),
  WorkRecordModule(),
  BarcodeEntryModule(),
  QualityModule(),
  QualityCommonModule(),
  ManualModule(),
  QualityDocumentModule(),
  DocumentSettingsModule(),
  SharedMasterModule(),
  SystemModule(),
  AccessControlModule(),
  // 共有ファイル・管理者の画面(ログイン前の画面は standaloneFeatureModules)
  AuthFilesModule(includeEntry: false),
  // ユーザー情報の表示(自分のイメージ)
  UserProfileModule(),
  // 通知(入口はダッシュボードの未読通知)
  AnnouncementModule(),
  // 帳票の出力(MVVM の機能。メニューは「帳票」のグループ)
  ReportModule(),
  // 生産シミュレーション(納期の調整・MRP の事前検証。MVVM の機能)
  SimulationModule(),
  // 承認一覧(各メニューのグループの末尾に並ぶよう、最後に置く)
  ApprovalModule(),
  // 照会(閲覧のみの台帳を、メニューのグループごとにタブで 1 画面にまとめる)
  InquiryFeatureModule(),
];
