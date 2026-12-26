import 'condition.dart';
import 'package:data_strategist/lib.dart';
import 'package:uuid/uuid.dart';

import 'definition.dart';
import 'file_transfer.dart';
import 'record.dart';
import 'updater.dart';

/// 絞り込み([filter]。項目のキー → 値。完全一致)を、取得元(DB)へ渡せる取得元。
///
/// 件数の多い台帳(ロットなど)が、全件を読まずに済むよう実装する。実装しない取得元は、
/// 一覧の画面が全件を読んでから同じ条件で絞る。実装する場合も、画面は同じ条件で絞り直す(結果は同じ)。
abstract interface class IFilterableEntityRepository implements IEntityRepository {
  Future<List<EntityRecord>> findFiltered(Map<String, String> filter, {required int take});
}

/// 台帳の問い合わせ([IQueryableEntityRepository.query] へ渡す)。
///
/// [keyword] は検索窓の文字、[sortKey]・[ascending] は利用者が選んだ並べ替え(項目のキー。取得元が持たない項目は無視してよい)、
/// [filter] は [IFilterableEntityRepository] と同じ絞り込み、[take] は読む行数の上限。
class EntityQuery {
  const EntityQuery({
    this.keyword = '',
    this.sortKey,
    this.ascending = true,
    this.filter = const {},
    this.skip = 0,
    this.take = 500,
    this.ids = const {},
    this.parentIds = const {},
  });

  final String keyword;
  final String? sortKey;
  final bool ascending;
  final Map<String, String> filter;

  /// 先頭から飛ばす行数(「さらに読み込む」の続き)。
  final int skip;
  final int take;

  /// 行の id で絞る(空のときは絞らない。表の中の表が、検索で見つかった子の親を引くときに使う)。
  final Set<String> ids;

  /// 親の id で絞る(空のときは絞らない。表の中の表が、表示している親の子をまとめて読むときに使う)。
  final Set<String> parentIds;
}

/// 台帳の問い合わせの結果。[total] は、条件に合う行の全件数([records] は[EntityQuery.skip] 行目から [EntityQuery.take] 件まで)。
class EntityPage {
  const EntityPage(this.records, {required this.total});

  final List<EntityRecord> records;
  final int total;
}

/// 検索窓の文字と並べ替えも、取得元(DB)へ渡せる取得元。
///
/// 件数が [EntityQuery.take] を超える台帳(履歴など)が実装する。画面は、最初の読み込みで全件に満たないとき([EntityPage.total] が
/// 行数より多いとき)だけ、検索窓・列の並べ替えのたびに問い合わせ直す(全件が読めているときは、これまでどおり画面が絞る。
/// 参照の名称も検索できる)。問い合わせ直すときの検索は、取得元が決めた列(コード・理由など)の部分一致になる。
abstract interface class IQueryableEntityRepository implements IFilterableEntityRepository {
  Future<EntityPage> query(EntityQuery query);
}

/// 実体の取得元(Repository)。一覧は [IDataRepository] で取得し、1件の取得・保存・削除を足す。
///
/// id は GraphQL の UUID を文字列として扱う。GraphQL 版は同じインターフェイスを実装し、
/// [EntityCatalog] への登録を差し替える。
abstract interface class IEntityRepository
    implements IDataRepository<List<EntityRecord>> {
  EntityDefinition get definition;

  Future<EntityRecord?> findById(String id);

  /// 所有する親([EntityDefinition.owner])またはツリーの親の子を返す。ツリーで null はトップ。
  Future<List<EntityRecord>> findByParent(String? parentId);

  /// 保存して保存後の値を返す。検証エラーは [EntityValidationException]。
  /// 空の id は新規(採番する)。
  Future<EntityRecord> save(EntityRecord record);

  /// 削除する(使用中かの判定は呼び出し側 [EntityCatalog.delete] が行う)。
  Future<void> remove(String id);
}

/// メモリ上の実装(サンプル・テスト用)。抽出条件・並び順は無視する
/// (絞り込みと並べ替えはテーブル側)。
class InMemoryEntityRepository implements IEntityRepository {
  InMemoryEntityRepository(
    this.definition, [
    List<EntityRecord>? seed,
    this.sampleUpdater = '管理者(かんりしゃ)',
  ]) : _records = [
         for (final r in seed ?? const <EntityRecord>[])
           _withAudit(r, sampleUpdater, _sampleSeedTime),
       ];

  /// サンプルの更新者(保存したときの更新者。台帳の「更新者」の列に出る)。
  final String sampleUpdater;

  /// 初期のサンプルの更新日時(固定)。
  static const _sampleSeedTime = '2026-12-01 09:00';

  /// 更新日時・更新者が無い行に、値を入れる(取得元がサンプルの画面でも、台帳の列に出す)。
  static EntityRecord _withAudit(EntityRecord r, String updater, String at) =>
      r.values.containsKey(entityUpdateAtKey)
      ? r
      : r.copyWith(
          values: {
            ...r.values,
            entityUpdateAtKey: at,
            entityUpdaterKey: updater,
          },
        );

  static String _now() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${n.year}-${two(n.month)}-${two(n.day)} ${two(n.hour)}:${two(n.minute)}';
  }

  @override
  final EntityDefinition definition;

  final List<EntityRecord> _records;

  @override
  Future<List<EntityRecord>> find({
    required int take,
    int skip = 0,
    Expression? predicate,
    SortExpression? orders,
  }) async => _records.skip(skip).take(take).toList();

  @override
  Future<EntityRecord?> findById(String id) async {
    for (final r in _records) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<List<EntityRecord>> findByParent(String? parentId) async => [
    for (final r in _records)
      if (r.parentId == parentId) r,
  ];

  @override
  Future<EntityRecord> save(EntityRecord record) async {
    final errors = <String, EntityFieldError>{};
    final values = <String, String>{};
    for (final f in definition.fields) {
      var value = record.valueOf(f.key).trim();
      // 別の項目がオン(トグル)で無効になっているときは、値を空にして検証しない
      final disabledBy = definition.fields.where(
        (o) =>
            o.kind == FieldKind.flag &&
            o.disables == f.key &&
            record.valueOf(o.key) == flagOn,
      );
      if (disabledBy.isNotEmpty) value = '';
      values[f.key] = value;
      final error = disabledBy.isNotEmpty ? null : _validate(f, value, record);
      if (error != null) errors[f.key] = error;
      // 別の項目がオンでなければ必須
      final unless = f.needUnless;
      if (error == null &&
          unless != null &&
          value.isEmpty &&
          record.valueOf(unless) != flagOn) {
        errors[f.key] = EntityFieldError.required;
      }
    }
    if (definition.isTree && record.id.isNotEmpty && record.parentId != null) {
      if (await _isSelfOrDescendant(record.id, record.parentId!)) {
        errors[EntityValidationException.parentKey] =
            EntityFieldError.parentCycle;
      }
    }
    for (final key in definition.uniqueKeys) {
      if (key.any((k) => (values[k] ?? '').isEmpty)) continue;
      final duplicated = _records.any(
        (r) =>
            r.id != record.id &&
            // 所有される実体は同じ親の中、それ以外は全体で調べる
            (definition.owner == null || r.parentId == record.parentId) &&
            key.every((k) => r.valueOf(k) == values[k]),
      );
      if (duplicated) {
        errors.putIfAbsent(key.first, () => EntityFieldError.duplicate);
      }
    }
    if (errors.isNotEmpty) throw EntityValidationException(errors);

    final saved = EntityRecord(
      id: record.id.isEmpty ? const Uuid().v4() : record.id,
      values: {
        ...values,
        entityUpdateAtKey: _now(),
        entityUpdaterKey: sampleUpdater,
      },
      parentId: record.parentId,
    );
    final i = _records.indexWhere((r) => r.id == saved.id);
    if (i >= 0) {
      _records[i] = saved;
    } else {
      _records.add(saved);
    }
    return saved;
  }

  @override
  Future<void> remove(String id) async =>
      _records.removeWhere((r) => r.id == id);

  /// [candidate] が [id] 自身かその子孫か(親にすると循環するか)。
  Future<bool> _isSelfOrDescendant(String id, String candidate) async {
    String? current = candidate;
    final seen = <String>{};
    while (current != null && seen.add(current)) {
      if (current == id) return true;
      current = (await findById(current))?.parentId;
    }
    return false;
  }

  EntityFieldError? _validate(
    FieldDefinition f,
    String value,
    EntityRecord record,
  ) {
    // 読み取り専用(集計)は、入力ではないので検証しない
    if (f.readOnly) return null;
    if (value.isEmpty) return f.required ? EntityFieldError.required : null;
    return switch (f.kind) {
      FieldKind.number => _validateNumber(f, value),
      FieldKind.flag => value == flagOn ? null : EntityFieldError.invalidChoice,
      FieldKind.file =>
        EntityFile.tryParse(value) == null
            ? EntityFieldError.invalidChoice
            : null,
      FieldKind.date => _validateDate(f, value, record),
      FieldKind.choice =>
        f.options.contains(value) ? null : EntityFieldError.invalidChoice,
      FieldKind.condition =>
        ConditionValue.tryParse(value) == null
            ? EntityFieldError.invalidCondition
            : null,
      _ => null,
    };
  }

  static EntityFieldError? _validateNumber(FieldDefinition f, String value) {
    final n = num.tryParse(value);
    if (n == null) return EntityFieldError.invalidNumber;
    if (f.ge != null && n < f.ge!) return EntityFieldError.belowMinimum;
    if (f.gt != null && n <= f.gt!) return EntityFieldError.notAboveMinimum;
    if (f.le != null && n > f.le!) return EntityFieldError.aboveMaximum;
    if (f.lt != null && n >= f.lt!) return EntityFieldError.notBelowMaximum;
    if (f.scale != null && _decimals(value) > f.scale!) {
      return EntityFieldError.tooManyDecimals;
    }
    return null;
  }

  /// 小数点以下の桁数(末尾の 0 は数えない。指数表記は展開した桁)。
  static int _decimals(String value) {
    final m = RegExp(r'^[+-]?(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$').firstMatch(value.trim());
    if (m == null) return 0;
    final frac = (m.group(2) ?? '').replaceFirst(RegExp(r'0+$'), '');
    final exp = int.tryParse(m.group(3) ?? '0') ?? 0;
    final d = frac.length - exp;
    return d < 0 ? 0 : d;
  }

  /// 日付の形式と、[FieldDefinition.notBefore](別の日付の項目以降)を検証する。
  static EntityFieldError? _validateDate(
    FieldDefinition f,
    String value,
    EntityRecord record,
  ) {
    if (!_isDate(value)) return EntityFieldError.invalidDate;
    final other = f.notBefore == null
        ? ''
        : record.valueOf(f.notBefore!).trim();
    // yyyy-MM-dd は文字列の比較で日付の前後になる
    if (other.isNotEmpty && _isDate(other) && value.compareTo(other) < 0) {
      return EntityFieldError.beforeOtherDate;
    }
    return null;
  }

  static bool _isDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    final d = DateTime.tryParse(value);
    return d != null &&
        '${d.year.toString().padLeft(4, '0')}-'
                '${d.month.toString().padLeft(2, '0')}-'
                '${d.day.toString().padLeft(2, '0')}' ==
            value;
  }
}

/// 入力中の値から、警告の項目(読み取り専用。値は DB のビューの列)の値を引く取得元。
///
/// 編集画面は、参照の項目などが変わるたびに [warningsFor] を呼び、空でない値を警告として出す(保存を止めない)。
/// 例: 受入実績で発注明細を選んだとき、外注の作業指示の前の工程に実績が無いと「スキップしている工程」を出す。
abstract interface class IEntityWarningSource {
  /// [values] = 画面の今の値(項目のキー → 値)。戻りは、警告の項目のキー → 値(空・無しは警告なし)。
  Future<Map<String, String>> warningsFor(Map<String, String> values);
}
