import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'definition.dart';
import 'record.dart';
import 'repository.dart';
import 'row_action_contributed_repository.dart';

/// 参照先の選択肢を返す処理。専用の画面を持つ実体(顧客・配送区分など)も、これで参照される側になれる。
typedef EntityOptionsLoader = Future<List<EntityOption>> Function();

/// アプリ全体の実体の登録簿。各機能が自分の実体を登録し、画面は実行時にここから引く。
///
/// 機能同士はコンパイル時に依存せず(参照先の実体が別の機能にあっても)、
/// 参照の選択肢・使用中の判定・子の台帳をキーで解決する。
///
/// パターン: Registry(実体のキーで定義・取得元を引く)
class EntityCatalog {
  final Map<String, IEntityRepository> _repositories = {};
  final Map<String, EntityOptionsLoader> _lookups = {};
  final Map<String, String> _lookupBacking = {};

  /// 実体を登録する。同じキーは後から登録したもので置き換える(GraphQL 版への差し替え)。
  void register(IEntityRepository repository) {
    final key = repository.definition.key;
    final extra = _rowActionContributions[key];
    _repositories[key] = extra == null || extra.isEmpty
        ? repository
        : RowActionContributedRepository(repository, extra);
  }

  final Map<String, List<RowAction>> _rowActionContributions = {};

  /// 別の機能の実体([entityKey])の台帳に、行の操作を足す(例: 返品の機能が、受注明細の「返品」を足す)。
  ///
  /// 足す側の機能がアプリに入っていなければ、操作は出ない(機能の追加・削除で、相手の機能を変えない)。
  /// 実体の登録の前後どちらで呼んでもよい。同じキーの操作は 1 つだけ。
  void contributeRowActions(String entityKey, List<RowAction> actions) {
    final known = _rowActionContributions.putIfAbsent(entityKey, () => []);
    for (final a in actions) {
      if (!known.any((k) => k.key == a.key)) known.add(a);
    }
    final current = _repositories[entityKey];
    if (current != null) {
      final inner = current is RowActionContributedRepository ? current.inner : current;
      _repositories[entityKey] = RowActionContributedRepository(inner, known);
    }
  }

  /// 専用の画面を持つ実体を、参照先として登録する(選択肢だけ返す)。
  ///
  /// [backing] は、選択肢の元になっている実体のキー(例: 顧客・外部供給者は利害関係者)。
  /// 指定すると、参照している側の使用中の判定を [backing] の実体の削除に反映する。
  void registerLookup(
    String entityKey,
    EntityOptionsLoader loader, {
    String? backing,
  }) {
    _lookups[entityKey] = loader;
    if (backing != null) _lookupBacking[entityKey] = backing;
  }

  EntityDefinition? definition(String entityKey) =>
      _repositories[entityKey]?.definition;

  IEntityRepository? repository(String entityKey) => _repositories[entityKey];

  /// 登録済みの実体のキー。
  Iterable<String> get entityKeys => _repositories.keys;

  /// [ownerKey] を親として持つ子の実体。
  List<EntityDefinition> childrenOf(String ownerKey) => [
    for (final r in _repositories.values)
      if (r.definition.owner == ownerKey) r.definition,
  ];

  /// 参照先の 1 件。登録が無い実体、または無い id は null。
  Future<EntityRecord?> recordOf(String entityKey, String id) async =>
      _repositories[entityKey]?.findById(id);

  /// 参照先の選択肢のうち、[field] の値が [value] に等しいものだけ([OptionFilter]用)。
  Future<List<EntityOption>> optionsMatching(
    String entityKey,
    String field,
    String value,
  ) async {
    final repository = _repositories[entityKey];
    if (repository == null) return const [];
    final records = await repository.find(take: _all);
    return [
      for (final r in records)
        if (r.valueOf(field) == value)
          EntityOption(r.id, await labelOf(repository.definition, r)),
    ];
  }

  /// 参照先の選択肢。登録が無い実体は空(画面は値をそのまま表示する)。
  Future<List<EntityOption>> options(String entityKey) async {
    final lookup = _lookups[entityKey];
    if (lookup != null) return lookup();
    final repository = _repositories[entityKey];
    if (repository == null) return const [];
    final records = await repository.find(take: _all);
    return [
      for (final r in records)
        EntityOption(r.id, await labelOf(repository.definition, r)),
    ];
  }

  /// 他の実体から選ぶときの表示。名称を参照先から借りる実体([EntityDefinition.nameReference])は、
  /// コード + 参照先の表示(例「E-001 I-1000 ユニットA」)。それ以外は [displayLabel]。
  Future<String> labelOf(
    EntityDefinition definition,
    EntityRecord record, {
    int depth = 0,
  }) async {
    final source = definition.nameReference;
    if (source == null) {
      // 名称(name)も借りる参照も無い実体(例: 受入実績)は、最初の参照先の表示を先頭に付ける(番号や数量だけでは、何の行か分からないため)
      if (definition.field('name') == null && depth < 2) {
        for (final f in definition.fields) {
          if (f.kind != FieldKind.reference) continue;
          final id = record.valueOf(f.key);
          final target = id.isEmpty ? null : _repositories[f.reference];
          final found = target == null ? null : await target.findById(id);
          if (found == null) continue;
          final head = await labelOf(
            target!.definition,
            found,
            depth: depth + 1,
          );
          final rest = displayLabel(definition, record);
          return rest == record.id || head.isEmpty
              ? (head.isEmpty ? rest : head)
              : '$head $rest';
        }
      }
      return displayLabel(definition, record);
    }
    final target = _repositories[source.reference];
    final id = record.valueOf(source.key);
    final borrowed = target == null || id.isEmpty
        ? ''
        : await _borrowedLabel(target, id);
    final code = record.valueOf('code').isNotEmpty
        ? record.valueOf('code')
        : record.valueOf('no');
    final parts = [
      if (code.isNotEmpty) code,
      if (borrowed.isNotEmpty) borrowed,
    ];
    return parts.isEmpty ? displayLabel(definition, record) : parts.join(' ');
  }

  Future<String> _borrowedLabel(IEntityRepository target, String id) async {
    final record = await target.findById(id);
    return record == null ? '' : await labelOf(target.definition, record);
  }

  /// 他の実体から選ぶときの表示(先頭の2項目をつなぐ。例「I-1000 ユニットA」)。
  static String displayLabel(EntityDefinition definition, EntityRecord record) {
    // 名称もコードも持たない実体(受注明細・生産計画など)は、取得元が値として返す symbol(番号)を表示にする。
    // UUID(record.id)のまま出ないようにするため。定義に symbol の項目があるものは、これまでどおり(項目の値)
    final symbol = definition.field('symbol') == null && definition.field('name') == null
        ? record.valueOf('symbol')
        : '';
    if (symbol.isNotEmpty) return symbol;
    final parts = [
      for (final f in definition.displayFields)
        if (record.valueOf(f.key).isNotEmpty) record.valueOf(f.key),
    ];
    return parts.isEmpty ? record.id : parts.join(' ');
  }

  /// 1件を削除する。配下(ツリーの子)や他の実体からの参照があれば [EntityInUseException]。
  /// 所有する子の台帳([EntityDefinition.owner])は、親と一緒に削除する。
  Future<void> delete(String entityKey, String id) async {
    final repository = _repositories[entityKey];
    if (repository == null) return;
    if (repository.definition.isTree &&
        (await repository.findByParent(id)).isNotEmpty) {
      throw EntityInUseException(entityKey, id, EntityBlockReason.hasChildren);
    }
    if (await _isReferenced(entityKey, id)) {
      throw EntityInUseException(entityKey, id, EntityBlockReason.referenced);
    }
    await _removeOwned(entityKey, id);
    await repository.remove(id);
  }

  Future<bool> _isReferenced(String entityKey, String id) async {
    for (final r in _repositories.values) {
      final fields = [
        for (final f in r.definition.fields)
          if (f.kind == FieldKind.reference &&
              (f.reference == entityKey ||
                  _lookupBacking[f.reference] == entityKey))
            f,
      ];
      if (fields.isEmpty) continue;
      for (final record in await r.find(take: _all)) {
        if (fields.any((f) => record.valueOf(f.key) == id)) return true;
      }
    }
    return false;
  }

  Future<void> _removeOwned(String ownerKey, String ownerId) async {
    for (final child in childrenOf(ownerKey)) {
      final repository = _repositories[child.key]!;
      for (final record in await repository.findByParent(ownerId)) {
        await _removeOwned(child.key, record.id);
        await repository.remove(record.id);
      }
    }
  }

  static const _all = 100000;
}

/// 実体の登録簿。実体は各機能のモジュールが登録する。
final entityCatalogProvider = Provider<EntityCatalog>((ref) => EntityCatalog());

/// 取得元の差し替え(GraphQL 版)。アプリが組み立てた [IEntityRepository] を渡すと、
/// 同じキーの実体を持つ機能のモジュールが、サンプル(メモリ上)の代わりにこれを登録簿へ登録する。
/// 既定は空(サンプルのまま)。
final entityRepositoryOverridesProvider = Provider<List<IEntityRepository>>(
  (ref) => const [],
);
