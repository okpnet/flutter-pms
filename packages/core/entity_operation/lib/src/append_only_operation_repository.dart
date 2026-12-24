import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';

import 'operation_failure.dart';

/// 追記のみの操作の実体の取得元。保存すると、DB の関数を 1 回呼ぶ。一覧は常に空、1 件の取得は null。
///
/// 台帳・更新・削除は無い(記録は追記のみ)。サブクラスは [execute] に、入力([EntityRecord])から DB の関数を呼ぶ処理だけを書く。
/// [execute] が [OperationFailure] を投げたときは、数量の誤りを項目のエラー、それ以外を種類つきの失敗に変える
/// ([translateOperationFailure])。
///
/// パターン: Template Method(保存の流れは同じで、呼ぶ関数だけが違う)・Adapter(画面の入力と DB の関数の呼び出しを変換する)
abstract class AppendOnlyOperationRepository implements IEntityRepository {
  AppendOnlyOperationRepository(this.definition);

  @override
  final EntityDefinition definition;

  /// 数量の項目のキー。OPR02 を、この項目のエラーにする。数量の入力が無い操作は null。
  String? get quantityKey =>
      definition.fields.any((f) => f.key == 'quantity') ? 'quantity' : null;

  /// DB の関数を呼ぶ。戻り値は、作られた記録の id を持つ [EntityRecord]。
  Future<EntityRecord> execute(EntityRecord record);

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    if (record.id.isNotEmpty) {
      throw UnsupportedError('${definition.key}: 追記のみの操作です(更新できません)');
    }
    try {
      return await execute(record);
    } on OperationFailure catch (e) {
      translateOperationFailure(e, quantityKey: quantityKey);
    }
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => const [];

  @override
  Future<EntityRecord?> findById(String id) async => null;

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => const [];

  @override
  Future<void> remove(String id) =>
      throw UnsupportedError('${definition.key}: 追記のみの操作です');
}
