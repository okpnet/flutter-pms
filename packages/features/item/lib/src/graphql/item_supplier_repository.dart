import 'package:data_strategist/lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';
import 'package:item_model/item_model.dart';
import 'package:pms_graphql/pms_graphql.dart' show AuditUser, AuditUserSource;

/// 品目仕入先(`itemsupplier`。DB の `mstr_item_supplier`)の取得元(GraphQL 版。書き込みできる)。
///
/// 親は品目(`mstr_item_id`)。単価(`cost`)は、仕入先の通貨のまま。基準通貨への換算額・レートが仮かどうか・通貨の記号は、
/// DB のビュー `v_item_supplier_cost`(最新のレート)の列を、そのまま出す(画面・Dart で換算しない)。
/// デリバリータイム(`delivery_time`。`interval`)は日数で出し入れする(時間・分は日数の小数にする)。
/// 言い値(`asking_price`)のときは、単価は空で出し、保存では 0 を送る(DB の単価は必須)。
/// 書き込みは、登録・更新・論理削除(`remove = true`)。更新者は、ログイン中の担当者を [AuditUserSource] で受けて送る。
/// 同じ品目に同じ仕入先を二重に登録できない(取得元が事前に検査する)。抽出条件・並び順は無視する(サンプルと同じ)。
///
/// パターン: Adapter(生成された読み込みの結果と、画面の [EntityRecord] を変換する)
class ItemSupplierRepository implements IEntityRepository {
  ItemSupplierRepository(this.definition, this.client, this.auditUser);

  @override
  final EntityDefinition definition;
  final GraphQLClient client;
  final AuditUserSource? auditUser;

  Future<AuditUser?> _updater() async =>
      auditUser == null ? null : auditUser!();

  static String _text(Object? v) => v == null ? '' : '$v';

  /// 間隔(`interval`)を日数にする(時・分・秒は日数の小数)。0 は空。
  static String _days(dynamic interval) {
    if (interval == null) return '';
    final days =
        (interval.days ?? 0) +
        (interval.hours ?? 0) / 24 +
        (interval.minutes ?? 0) / 1440 +
        (interval.seconds ?? 0) / 86400;
    if (days == 0) return '0';
    return days == days.roundToDouble()
        ? '${days.round()}'
        : days.toStringAsFixed(2);
  }

  /// 日数を、送る間隔にする(整数の日と、残りの時間)。
  static Map<String, dynamic>? _interval(String days) {
    final v = num.tryParse(days.trim());
    if (v == null) return null;
    final whole = v.truncate();
    final rest = ((v - whole) * 24).round();
    return {'days': whole, if (rest != 0) 'hours': rest};
  }

  Never _throwMapped(OperationException e) => throw e;

  EntityRecord _record(
    Query$ItemSupplierPageRead$allMstrItemSuppliers$nodes n,
    Query$ItemSupplierCostPageRead$allVItemSupplierCosts$nodes? cost,
  ) {
    final asking = n.askingPrice ?? false;
    return EntityRecord(
      id: n.mstrItemSupplierId,
      parentId: n.mstrItemId,
      values: {
        'supplier': _text(n.mstrStakeholderId),
        'days': _days(n.deliveryTime),
        'lot': _text(n.minimumLotSize),
        'cost': asking ? '' : _text(n.cost),
        'asking': asking ? flagOn : '',
        'currency_symbol': _text(cost?.currencySymbol),
        'cost_base': asking ? '' : _text(cost?.costBase),
        'rate_provisional': cost?.provisional == true ? flagOn : '',
      },
    );
  }

  /// 通貨・換算額(ビュー `v_item_supplier_cost`)を、品目仕入先の ID ごとに引く。
  Future<Map<String, Query$ItemSupplierCostPageRead$allVItemSupplierCosts$nodes>>
  _costs() async {
    final result = await client.query$ItemSupplierCostPageRead(
      Options$Query$ItemSupplierCostPageRead(
        variables: Variables$Query$ItemSupplierCostPageRead.fromJson({
          'first': 100000,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    return {
      for (final c
          in result.parsedData?.allVItemSupplierCosts?.nodes ??
              const <Query$ItemSupplierCostPageRead$allVItemSupplierCosts$nodes?>[])
        if (c != null) c.mstrItemSupplierId: c,
    };
  }

  Future<List<EntityRecord>> _read(
    int first,
    int offset,
    Map<String, dynamic> filter,
  ) async {
    final result = await client.query$ItemSupplierPageRead(
      Options$Query$ItemSupplierPageRead(
        variables: Variables$Query$ItemSupplierPageRead.fromJson({
          'first': first,
          'offset': offset,
          if (filter.isNotEmpty) 'filter': filter,
        }),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final costs = await _costs();
    return [
      for (final n
          in result.parsedData?.allMstrItemSuppliers?.nodes ??
              const <Query$ItemSupplierPageRead$allMstrItemSuppliers$nodes?>[])
        if (n != null) _record(n, costs[n.mstrItemSupplierId]),
    ];
  }

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) => _read(take, skip, const {});

  @override
  Future<EntityRecord?> findById(String id) async {
    final rows = await _read(1, 0, {
      'mstrItemSupplierId': {'equalTo': id},
    });
    return rows.isEmpty ? null : rows.first;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => parentId == null
      ? const []
      : _read(1000, 0, {
          'mstrItemId': {'equalTo': parentId},
        });

  /// 必須・数値・下限・言い値と単価の関係・同じ品目での仕入先の重複を検査する。
  Future<void> _validate(EntityRecord r) async {
    String t(String k) => r.valueOf(k).trim();
    final errors = <String, EntityFieldError>{};
    final asking = t('asking') == flagOn;
    if (t('supplier').isEmpty) errors['supplier'] = EntityFieldError.required;
    final days = num.tryParse(t('days'));
    if (t('days').isEmpty) {
      errors['days'] = EntityFieldError.required;
    } else if (days == null) {
      errors['days'] = EntityFieldError.invalidNumber;
    } else if (days < 0) {
      errors['days'] = EntityFieldError.belowMinimum;
    }
    final lot = num.tryParse(t('lot'));
    if (t('lot').isEmpty) {
      errors['lot'] = EntityFieldError.required;
    } else if (lot == null) {
      errors['lot'] = EntityFieldError.invalidNumber;
    } else if (lot <= 0) {
      errors['lot'] = EntityFieldError.notAboveMinimum;
    }
    if (!asking) {
      final cost = num.tryParse(t('cost'));
      if (t('cost').isEmpty) {
        errors['cost'] = EntityFieldError.required;
      } else if (cost == null) {
        errors['cost'] = EntityFieldError.invalidNumber;
      } else if (cost < 0) {
        errors['cost'] = EntityFieldError.belowMinimum;
      }
    }
    if (errors.isEmpty && r.parentId != null && t('supplier').isNotEmpty) {
      final same = await findByParent(r.parentId);
      if (same.any((x) => x.id != r.id && x.valueOf('supplier') == t('supplier'))) {
        errors['supplier'] = EntityFieldError.duplicate;
      }
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);
  }

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    await _validate(record);
    String t(String k) => record.valueOf(k).trim();
    final asking = t('asking') == flagOn;
    final au = await _updater();
    final vars = <String, dynamic>{
      'mstrStakeholderId': t('supplier'),
      'deliveryTime': _interval(t('days')),
      'minimumLotSize': t('lot'),
      'cost': asking ? '0' : t('cost'),
      'askingPrice': asking,
      if (au != null) 'updateUserId': au.staffId,
      if (au != null) 'updateUserHistoryId': au.staffHistoryId,
    };
    final String id;
    if (record.id.isEmpty) {
      final parent = record.parentId;
      if (parent == null) throw StateError('品目仕入先は、品目の下に登録します');
      final result = await client.mutate$ItemSupplierPageCreate(
        Options$Mutation$ItemSupplierPageCreate(
          variables: Variables$Mutation$ItemSupplierPageCreate.fromJson({
            ...vars,
            'mstrItemId': parent,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) _throwMapped(e);
      final created = result.parsedData?.createMstrItemSupplier?.mstrItemSupplier;
      if (created == null) throw StateError('品目仕入先を登録できませんでした');
      id = created.mstrItemSupplierId;
    } else {
      id = record.id;
      final result = await client.mutate$ItemSupplierPageEdit(
        Options$Mutation$ItemSupplierPageEdit(
          variables: Variables$Mutation$ItemSupplierPageEdit.fromJson({
            ...vars,
            'mstrItemSupplierId': id,
          }),
        ),
      );
      final e = result.exception;
      if (e != null) _throwMapped(e);
    }
    // 保存のあと読み直す(同じ値の更新は履歴のトリガーが握りつぶし、応答の行が null になるため)
    return (await findById(id)) ?? record;
  }

  @override
  Future<void> remove(String id) async {
    final au = await _updater();
    final result = await client.mutate$ItemSupplierPageRemove(
      Options$Mutation$ItemSupplierPageRemove(
        variables: Variables$Mutation$ItemSupplierPageRemove(
          mstrItemSupplierId: id,
          remove: true,
          updateUserId: au?.staffId,
          updateUserHistoryId: au?.staffHistoryId,
        ),
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
  }
}
