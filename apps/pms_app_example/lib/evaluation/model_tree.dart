import 'package:gql/ast.dart';
import 'package:gql/language.dart';

/// モデルクラスのプロパティ 1 つ(GraphQL の読み込みの項目 1 つ)。
///
/// 物理名は応答のキー(別名があれば別名。生成されるモデルクラスのプロパティ名)、論理名(ja)は
/// DB の列コメント(スキーマの説明文)。ネストしたクラスは [children] に入る。
class ModelNode {
  ModelNode({
    required this.property,
    required this.field,
    required this.type,
    required this.logical,
    required this.common,
    List<ModelNode>? children,
  }) : children = children ?? [];

  /// 物理名(モデルクラスのプロパティ名)。
  final String property;

  /// スキーマ上の項目名(別名の元)。
  final String field;

  /// スキーマ上の型名(`!`・`[]` を除く)。
  final String type;

  /// 論理名(ja)。説明文が日本語でないとき(関連の自動の説明など)は空。
  final String logical;

  /// DB の共通列(版・symbol・備考・更新日・削除・更新者)か。
  final bool common;

  final List<ModelNode> children;

  bool get isLeaf => children.isEmpty;
}

/// DB の共通列(スキーマの項目名)。更新者は、履歴 ID + ID の関連(ネストしたクラス)で読む。
const commonColumnFields = [
  'revision',
  'symbol',
  'remarks',
  'updateAt',
  'remove',
];

/// 更新者の関連の項目名の前置き(`historyInfoStaffByUpdateUserHistoryIdAndUpdateUserId`)。
const updateUserFieldPrefix = 'historyInfoStaffByUpdateUser';

bool isCommonField(String field) =>
    commonColumnFields.contains(field) ||
    field.startsWith(updateUserFieldPrefix);

final _japanese = RegExp(r'[぀-ヿ㐀-鿿]');

/// 型の参照から、名前だけを取る(`!`・リストを外す)。
String typeNameOf(TypeNode t) => switch (t) {
  NamedTypeNode() => t.name.value,
  ListTypeNode() => typeNameOf(t.type),
  _ => '',
};

/// スキーマの型 → 項目名 → 定義。
class SchemaIndex {
  SchemaIndex(String schemaText) {
    for (final d in parseString(schemaText).definitions) {
      if (d is ObjectTypeDefinitionNode) {
        final m = types.putIfAbsent(d.name.value, () => {});
        for (final f in d.fields) {
          m[f.name.value] = f;
        }
      }
    }
  }

  final Map<String, Map<String, FieldDefinitionNode>> types = {};

  FieldDefinitionNode? field(String type, String name) => types[type]?[name];

  /// 型が持つ DB の共通列の項目名(あるものだけ。ビューなどは持たない)。
  List<String> commonFieldsOf(String type) => [
    for (final f in commonColumnFields)
      if (types[type]?.containsKey(f) ?? false) f,
    if ((types[type]?.keys ?? const <String>[]).any(
      (k) => k.startsWith(updateUserFieldPrefix),
    ))
      updateUserFieldPrefix,
  ];
}

/// 読み込みの検索(`*_read.graphql`)と、スキーマから、モデルクラスのプロパティのツリーを作る。
///
/// 根は、一覧の `nodes` の 1 行(1 件のモデルクラス)。`totalCount`・`pageInfo` は含めない。
/// 戻り値の [ModelTreeResult.rowType] は 1 件の型名(共通列の検査に使う)。
ModelTreeResult buildModelTree({
  required String query,
  required SchemaIndex schema,
}) {
  final op = parseString(
    query,
  ).definitions.whereType<OperationDefinitionNode>().first;
  final queryType = 'Query';
  final root = op.selectionSet.selections.whereType<FieldNode>().first;
  final rootType = typeNameOf(schema.field(queryType, root.name.value)!.type);
  final nodes = root.selectionSet?.selections
      .whereType<FieldNode>()
      .where((f) => f.name.value == 'nodes')
      .firstOrNull;
  if (nodes == null) {
    return ModelTreeResult(
      rootType,
      _children(root.selectionSet!, rootType, schema),
    );
  }
  final rowType = typeNameOf(schema.field(rootType, 'nodes')!.type);
  return ModelTreeResult(
    rowType,
    _children(nodes.selectionSet!, rowType, schema),
  );
}

class ModelTreeResult {
  ModelTreeResult(this.rowType, this.tree);
  final String rowType;
  final List<ModelNode> tree;
}

List<ModelNode> _children(
  SelectionSetNode set,
  String type,
  SchemaIndex schema,
) {
  final out = <ModelNode>[];
  for (final s in set.selections) {
    if (s is InlineFragmentNode) {
      out.addAll(_children(s.selectionSet, type, schema));
      continue;
    }
    if (s is! FieldNode || s.name.value == '__typename') continue;
    final def = schema.field(type, s.name.value);
    final t = def == null ? '' : typeNameOf(def.type);
    final desc = (def?.description?.value ?? '')
        .trim()
        .split('\n')
        .first
        .trim();
    out.add(
      ModelNode(
        property: s.alias?.value ?? s.name.value,
        field: s.name.value,
        type: t,
        logical: _japanese.hasMatch(desc) ? desc : '',
        common: isCommonField(s.name.value),
        children: s.selectionSet == null
            ? null
            : _children(s.selectionSet!, t, schema),
      ),
    );
  }
  return out;
}
