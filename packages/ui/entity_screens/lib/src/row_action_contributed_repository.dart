import 'package:data_strategist/lib.dart';

import 'definition.dart';
import 'record.dart';
import 'repository.dart';

/// 取得元に、別の機能が足した行の操作を、定義だけに加えて包む。読み書きは元の取得元に任せる。
///
/// パターン: Decorator
class RowActionContributedRepository implements IEntityRepository {
  RowActionContributedRepository(this.inner, List<RowAction> extra)
    : definition = inner.definition.withExtraRowActions(extra);

  /// 元の取得元。
  final IEntityRepository inner;

  @override
  final EntityDefinition definition;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => inner.find(take: take, skip: skip, predicate: predicate, orders: orders);

  @override
  Future<EntityRecord?> findById(String id) => inner.findById(id);

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) => inner.findByParent(parentId);

  @override
  Future<EntityRecord> save(EntityRecord record) => inner.save(record);

  @override
  Future<void> remove(String id) => inner.remove(id);
}
