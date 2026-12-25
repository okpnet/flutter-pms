import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:item_model/item_model.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;

import '../entities/bom_definition.dart';

/// 部品表(`bom`。DB の `mstr_item_tree`)の取得元(GraphQL 版)。
///
/// 親のある行(= 部品)だけを読む。書き込めるのは所要量と備考だけ(更新。更新者は [AuditUserSource] で受ける)。
/// 登録・削除はしない(品目体系の仕事)。数量は 0 より大きく、小数 6 桁まで(DB の列と同じ)。
/// 抽出条件・並び順は無視する。
///
/// パターン: Adapter(生成された読み込みの結果と、画面の [EntityRecord] を変換する)
class BomRepository implements IEntityRepository {
  BomRepository(this.client, this.auditUser);

  final GraphQLClient client;
  final AuditUserSource? auditUser;

  @override
  EntityDefinition get definition => bomDefinition;

  Future<AuditUser?> _updater() async => auditUser == null ? null : auditUser!();

  static String _number(String? v) {
    if (v == null || v.isEmpty) return '';
    final n = num.tryParse(v);
    if (n == null) return v;
    return n == n.roundToDouble() ? '${n.round()}' : '$n';
  }

  Future<List<EntityRecord>> _read(int first, int offset, {String? id}) async {
    final result = await client.query$BomPageRead(
      Options$Query$BomPageRead(
        variables: Variables$Query$BomPageRead(
          first: first,
          offset: offset,
          filter: Input$MstrItemTreeFilter(
            parentMstrItemId: Input$UUIDFilter(isNull: false),
            mstrItemTreeId: id == null ? null : Input$UUIDFilter(equalTo: id),
          ),
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes = result.parsedData?.allMstrItemTrees?.nodes ?? const [];
    return [
      for (final n in nodes)
        if (n != null)
          EntityRecord(
            id: n.mstrItemTreeId,
            values: {
              'parent': n.parentMstrItemId ?? '',
              'item': n.mstrItemId,
              'quantity': _number(n.quantity),
              'remarks': n.remarks ?? '',
            },
          ),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip);

  @override
  Future<EntityRecord?> findById(String id) async => (await _read(1, 0, id: id)).firstOrNull;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    if (record.id.isEmpty) {
      throw UnsupportedError('${definition.key}: 行は追加できません(品目体系で登録します)');
    }
    final raw = record.valueOf('quantity').trim();
    final q = num.tryParse(raw);
    final errors = <String, EntityFieldError>{};
    if (raw.isEmpty) {
      errors['quantity'] = EntityFieldError.required;
    } else if (q == null) {
      errors['quantity'] = EntityFieldError.invalidNumber;
    } else if (q <= 0) {
      errors['quantity'] = EntityFieldError.notAboveMinimum;
    } else if (raw.contains('.') && raw.split('.').last.length > 6) {
      errors['quantity'] = EntityFieldError.tooManyDecimals;
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);
    final au = await _updater();
    final result = await client.mutate$BomPageEdit(
      Options$Mutation$BomPageEdit(
        variables: Variables$Mutation$BomPageEdit(
          mstrItemTreeId: record.id,
          quantity: raw,
          remarks: record.valueOf('remarks'),
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    // 保存のあと読み直す(同じ値の更新は履歴のトリガーが握りつぶし、応答の行が null になるため)
    return (await findById(record.id)) ?? record;
  }

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 行は削除できません');
}
