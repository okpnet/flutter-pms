import 'package:entity_screens/entity_screens.dart';

/// レポートマスタ(画面ごとの標準 + 使えるレポート)の台帳の定義。生成された定義(`report`)の代わりに使う(手書き)。
///
/// 画面(アクセスパス)・コード・名前・版・標準(DB 関数でだけ切り替える)・ファイル(帳票の定義の JSON。実体は PocketBase)・備考。
/// 行の操作「この画面の標準にする」(`set_default`)は、モジュールが処理する。
const reportMasterDefinition = EntityDefinition(
  key: 'report',
  fields: [
    // 別の機能の実体(アクセスパス)への参照。サンプルでは空。GraphQL 版は、保存のときに必須にする
    FieldDefinition(
      key: 'accesspath',
      kind: FieldKind.reference,
      reference: 'accesspath',
      required: false,
    ),
    FieldDefinition(key: 'code'),
    FieldDefinition(key: 'name'),
    // レコードレポート(1 件 + 子)か。オフはリストレポート(一覧)。標準は画面と種類ごとに 1 件
    FieldDefinition(key: 'is_record', kind: FieldKind.flag, required: false),
    FieldDefinition(
      key: 'revision',
      kind: FieldKind.number,
      required: false,
      readOnly: true,
    ),
    FieldDefinition(
      key: 'is_default',
      kind: FieldKind.choice,
      required: false,
      readOnly: true,
      options: ['はい', 'いいえ'],
    ),
    FieldDefinition(key: 'file', kind: FieldKind.file, required: false),
    FieldDefinition(
      key: 'remarks',
      kind: FieldKind.multiline,
      required: false,
    ),
  ],
  rowActions: [RowAction(key: 'set_default', target: '')],
);
