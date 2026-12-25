import 'package:data_strategist/lib.dart';

import 'definition.dart';
import 'record.dart';
import 'repository.dart';

/// 取得元に、別の機能が足した行の操作を、定義だけに加えて包む。読み書きは元の取得元に任せる。
///
/// パターン: Decorator
class RowActionContributedRepository implements IQueryableEntityRepository {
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

  /// 元の取得元が絞り込みを渡せるときは渡し、渡せないときは全件を読んで絞る。
  @override
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take}) async {
    final i = inner;
    if (i is IFilterableEntityRepository) return i.findFiltered(filter, take: take);
    return [
      for (final r in await i.find(take: take))
        if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
    ];
  }

  /// 元の取得元が問い合わせを渡せるときは渡し、渡せないときは全件を読む(画面が絞る)。
  @override
  Future<EntityPage> query(EntityQuery query) async {
    final i = inner;
    if (i is IQueryableEntityRepository) return i.query(query);
    final rows = [
      for (final r in await findFiltered(query.filter, take: 100000))
        if ((query.ids.isEmpty || query.ids.contains(r.id)) &&
            (query.parentIds.isEmpty || query.parentIds.contains(r.parentId)))
          r,
    ];
    return EntityPage(rows, total: rows.length);
  }

  @override
  Future<EntityRecord?> findById(String id) => inner.findById(id);

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) => inner.findByParent(parentId);

  @override
  Future<EntityRecord> save(EntityRecord record) => inner.save(record);

  @override
  Future<void> remove(String id) => inner.remove(id);
}
