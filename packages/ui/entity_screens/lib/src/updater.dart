/// 更新者の表示(台帳の「更新者」の列)。
///
/// 各画面の取得元が、読み込んだ行の `update_user`(更新者の担当者。名前・読みの辞書つき)から
/// 表示の文字を作って、[EntityRecord.values] の [entityUpdaterKey] に入れる。
/// 台帳は、どれかの行にこの値があるときだけ列を出す(編集・保存の対象にはしない)。
library;

/// 更新者の表示を入れる値のキー(実体の定義の項目ではない)。
const String entityUpdaterKey = 'update_user_name';

/// 更新日時の表示(`yyyy-MM-dd HH:mm`)を入れる値のキー。
const String entityUpdateAtKey = 'update_at';

/// 読み込んだ行 [node](生成されたモデルの行、または JSON の Map)から、更新者の表示
/// (`名前`、読みがあれば `名前(読み)`)を作る。更新者を読み込んでいない行は空の Map。
///
/// 生成された型は画面ごとに別のため、プロパティ名(`update_user`・`name`・`value.nodes`)で読む。
Map<String, String> entityUpdaterValue(dynamic node) {
  final label = _updaterLabel(node);
  final at = _updateAtText(node);
  return {
    if (at.isNotEmpty) entityUpdateAtKey: at,
    if (label.isNotEmpty) entityUpdaterKey: label,
  };
}

/// 更新日時(生成された型は `updateAt`(DateTime)、JSON の Map は `updateAt`(日時の文字列))。
String _updateAtText(dynamic node) {
  try {
    final raw = node is Map ? node['updateAt'] : node.updateAt;
    final at = raw is DateTime ? raw : DateTime.tryParse('$raw');
    if (at == null) return '';
    final l = at.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  } catch (_) {
    return '';
  }
}

// ignore_for_file: avoid_dynamic_calls
String _updaterLabel(dynamic node) {
  try {
    final name = node is Map
        ? _fromMap(node, 'sharedDictionaryBySharedDictionaryNameId')
        : _fromTyped(node, false);
    final reading = node is Map
        ? _fromMap(node, 'sharedDictionaryBySharedDictionaryPronunciationId')
        : _fromTyped(node, true);
    if (name.isEmpty) return reading;
    return reading.isEmpty || reading == name ? name : '$name($reading)';
  } catch (_) {
    return '';
  }
}

String _fromTyped(dynamic node, bool pronunciation) {
  final appellation = node.update_user?.name;
  if (appellation == null) return '';
  final dictionary = pronunciation
      ? appellation.sharedDictionaryBySharedDictionaryPronunciationId
      : appellation.sharedDictionaryBySharedDictionaryNameId;
  final nodes = dictionary?.value?.nodes;
  if (nodes == null) return '';
  for (final v in nodes) {
    final text = v?.dictionaryValue;
    if (text is String && text.isNotEmpty) return text;
  }
  return '';
}

String _fromMap(Map node, String dictionaryKey) {
  final appellation = (node['update_user'] as Map?)?['name'] as Map?;
  final nodes =
      (((appellation?[dictionaryKey] as Map?)?['value']) as Map?)?['nodes']
          as List?;
  for (final v in nodes ?? const []) {
    final text = (v as Map?)?['dictionaryValue'];
    if (text is String && text.isNotEmpty) return text;
  }
  return '';
}
