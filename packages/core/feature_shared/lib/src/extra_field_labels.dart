import 'package:entity_screens/entity_screens.dart';

/// 生成された表示名([base])に、手書きの行の操作などの項目名([extra])を足す(Decorator)。
///
/// 生成物は再生成で上書きされるため、行の操作(`RowAction`)の名前は、機能のモジュールが持つ文字([extra])として足す。
/// キーは `<実体のキー>.<項目(操作)のキー>`(例 `order.complaint`)。ない項目は [base] に任せる。
class ExtraFieldLabels implements EntityLabels {
  const ExtraFieldLabels(this.base, this.extra, {this.entities = const {}, this.reverses = const {}});

  final EntityLabels base;
  final Map<String, String> extra;

  /// 手書きの実体の名称(キー = 実体のキー)。
  final Map<String, String> entities;

  /// 手書きの関連する一覧の見出し(キー = `<実体のキー>.<関連する実体のキー>`)。
  final Map<String, String> reverses;

  @override
  String entity(String entityKey) => entities[entityKey] ?? base.entity(entityKey);

  @override
  String field(String entityKey, String fieldKey) => extra['$entityKey.$fieldKey'] ?? base.field(entityKey, fieldKey);

  @override
  String reverse(String entityKey, String reverseEntityKey) =>
      reverses['$entityKey.$reverseEntityKey'] ?? base.reverse(entityKey, reverseEntityKey);
}

/// 行の操作「レコード帳票」(選んだ 1 件 + 子を帳票にする)のキー。機能の台帳が [withRecordReportAction] で足すと、
/// [EntityFeatureModule] が処理する(名前も [EntityFeatureModule] が言語に合わせて出す)。
const String recordReportActionKey = 'report_record';

/// 実体の定義に、行の操作「レコード帳票」を足した定義を返す(選んだ 1 件の項目と、所有する子の台帳・明細を帳票にする)。
/// 帳票の出力の機能を組み込むアプリ(`entityReportEnabledProvider` が true)で使える。
EntityDefinition withRecordReportAction(EntityDefinition d) =>
    withRowAction(d, const RowAction(key: recordReportActionKey, target: ''));

/// [keys] の実体の定義だけに、行の操作「レコード帳票」を足した一覧を返す(機能のモジュールの `definitions` で使う)。
List<EntityDefinition> withRecordReportActions(Iterable<EntityDefinition> defs, Set<String> keys) => [
  for (final d in defs) keys.contains(d.key) ? withRecordReportAction(d) : d,
];

/// 実体の定義に、行の操作を 1 つ足した定義を返す(生成された定義は直接編集しない)。
EntityDefinition withRowAction(EntityDefinition d, RowAction action) => EntityDefinition(
  key: d.key,
  fields: d.fields,
  owner: d.owner,
  isTree: d.isTree,
  treeTitle: d.treeTitle,
  treeTags: d.treeTags,
  inlineInOwner: d.inlineInOwner,
  uniqueKeys: d.uniqueKeys,
  reverseLists: d.reverseLists,
  nest: d.nest,
  viewOnly: d.viewOnly,
  fixedRows: d.fixedRows,
  rowActions: [...d.rowActions, action],
  inMenu: d.inMenu,
  compactFlags: d.compactFlags,
  confirmSave: d.confirmSave,
);

/// 実体の定義に、関連する実体の一覧を 1 つ足した定義を返す(編集画面の下に出す。[ReverseList.editable] なら追加・編集もできる)。
EntityDefinition withReverseList(EntityDefinition d, ReverseList reverse) => withFields(d, d.fields, reverses: [...d.reverseLists, reverse]);

/// 実体の定義の項目(または関連する実体の一覧)だけを入れ替えた定義を返す(例: 台帳の列から項目を外す)。
EntityDefinition withFields(EntityDefinition d, List<FieldDefinition> fields, {List<ReverseList>? reverses}) => EntityDefinition(
  key: d.key,
  fields: fields,
  owner: d.owner,
  isTree: d.isTree,
  treeTitle: d.treeTitle,
  treeTags: d.treeTags,
  inlineInOwner: d.inlineInOwner,
  uniqueKeys: d.uniqueKeys,
  reverseLists: reverses ?? d.reverseLists,
  nest: d.nest,
  viewOnly: d.viewOnly,
  fixedRows: d.fixedRows,
  rowActions: d.rowActions,
  inMenu: d.inMenu,
  compactFlags: d.compactFlags,
  confirmSave: d.confirmSave,
);
