/// 実体の1件。値はすべて文字列で持つ(種類ごとの検証はリポジトリが行う)。
class EntityRecord {
  const EntityRecord({required this.id, required this.values, this.parentId});

  /// GraphQL の UUID を文字列として扱う。
  final String id;

  /// 項目のキー → 値。参照は参照先の id、選択は選択肢の文字列。
  final Map<String, String> values;

  /// 所有する親の id(子の台帳)、またはツリーの親の id(トップは null)。
  final String? parentId;

  String valueOf(String key) => values[key] ?? '';

  EntityRecord copyWith({Map<String, String>? values, String? parentId}) =>
      EntityRecord(
        id: id,
        values: values ?? this.values,
        parentId: parentId ?? this.parentId,
      );

  /// 親を外した(トップにした)コピー。
  EntityRecord withoutParent() => EntityRecord(id: id, values: values);

  /// エラー追跡用のJSON。復元には使用しない。
  Map<String, Object?> toJson() => {
    'id': id,
    'parentId': parentId,
    'values': values,
  };
}

/// 参照先として選ぶときの1件。
class EntityOption {
  const EntityOption(this.id, this.label);

  final String id;
  final String label;

  Map<String, Object?> toJson() => {'id': id, 'label': label};
}

/// 検証エラーの種類(画面が文字列に変換する)。
enum EntityFieldError {
  required,
  invalidNumber,
  invalidDate,
  invalidChoice,

  /// 条件(演算子 + 値)として読めない。
  invalidCondition,

  /// ファイルのアップロードに失敗した(保存先へ上げられなかった)。
  uploadFailed,

  /// 下限([FieldDefinition.ge])を下回っている(以上でない)。
  belowMinimum,

  /// 下限([FieldDefinition.gt])より大きくない。
  notAboveMinimum,

  /// 上限([FieldDefinition.le])を上回っている(以下でない)。
  aboveMaximum,

  /// 上限([FieldDefinition.lt])より小さくない。
  notBelowMaximum,

  /// 小数の桁が多すぎる([FieldDefinition.scale])。保存すると丸められるため拒否する。
  tooManyDecimals,

  /// 別の日付の項目([FieldDefinition.notBefore])より前になっている。
  beforeOtherDate,

  /// 排他の参照([FieldDefinition.exclusiveWith])で、両方が選ばれている。
  bothSelected,

  /// 子が存在する間は外せない([FieldDefinition.lockedBy])。
  lockedByChildren,
  parentCycle,

  /// 重複を認めない項目の組([EntityDefinition.uniqueKeys])が、ほかの1件と同じ。
  duplicate,

  /// 確定済みの期間(為替レートの確定日以前)のため、登録・変更・取り消しできない。
  periodLocked,
}

/// 入力の検証に失敗したときの例外。項目のキー(親は `_parent`)ごとのエラーを持つ。
class EntityValidationException implements Exception {
  const EntityValidationException(this.errors);

  /// 親(ツリー)に関するエラーのキー。
  static const parentKey = '_parent';

  final Map<String, EntityFieldError> errors;

  @override
  String toString() => 'EntityValidationException($errors)';
}

/// 保存・実行の失敗の種類(入力の項目の誤りではないもの)。画面が、多言語の文に変換して出す。
enum EntityFailureKind {
  /// 対象が無い(すでに処理された・削除された)。
  notFound,

  /// 今の状態では実行できない。
  notAllowed,

  /// 入力・数量が正しくない(項目を特定できない)。
  invalidInput,

  /// 棚に場所が設定されていない。
  noLocation,

  /// サーバーに接続できない。
  unavailable,
}

/// 保存・実行の失敗(種類つき)。項目の誤りは [EntityValidationException]、それ以外の失敗はこの例外で種類を渡す。
class EntityFailureException implements Exception {
  const EntityFailureException(this.kind);

  final EntityFailureKind kind;

  @override
  String toString() => 'EntityFailureException(${kind.name})';
}

/// 削除できない理由。
enum EntityBlockReason { hasChildren, referenced }

/// 他で使用中などで削除できないときの例外。
class EntityInUseException implements Exception {
  const EntityInUseException(this.entityKey, this.id, this.reason);

  final String entityKey;
  final String id;
  final EntityBlockReason reason;

  @override
  String toString() => 'EntityInUseException($entityKey, $id, ${reason.name})';
}
