/// 参照先から引いた表示専用の値(名称・読み)を、読み込みの結果(JSON の Map)から取り出す。
///
/// 読み込みの入れ子(設備の品目・場所の部署・事業所など)は、生成された型を経由せず `toJson()` の Map で読む。
/// 型が無い・値が無いときは空文字(エラーにしない)。パターン: Adapter
library;

/// 呼称(`sharedAppellationByNames` の結果)の、辞書(`Name`・`Pronunciation`)の値。
String appellationValue(Object? appellation, String which) {
  if (appellation is! Map) return '';
  final dictionary =
      appellation['sharedDictionaryBySharedDictionary${which}Id'];
  if (dictionary is! Map) return '';
  final value = dictionary['value'];
  final nodes = value is Map ? value['nodes'] : null;
  if (nodes is! List) return '';
  for (final n in nodes) {
    final v = n is Map ? n['dictionaryValue'] : null;
    if (v != null && '$v'.isNotEmpty) return '$v';
  }
  return '';
}

String appellationName(Object? appellation) =>
    appellationValue(appellation, 'Name');

String appellationPronunciation(Object? appellation) =>
    appellationValue(appellation, 'Pronunciation');

/// Map の入れ子を、キーの並びでたどる(途中が無ければ null)。
Object? at(Object? source, List<String> path) {
  Object? current = source;
  for (final key in path) {
    if (current is! Map) return null;
    current = current[key];
  }
  return current;
}

/// 設備の占有範囲(奥行き × 横 × 高さ / 重さ。値の後ろに単位)を 1 つの文字列にする。量が無いものは飛ばす。
String envelopeText(Object? envelope) {
  final row = at(envelope, ['nodes']);
  if (row is! List || row.isEmpty) return '';
  String part(String key) {
    final m = at(row.first, [key]);
    final v = at(m, ['measurementValue']);
    if (v == null || '$v'.isEmpty) return '';
    final unit = appellationName(at(m, ['unit', 'labels']));
    return unit.isEmpty ? '$v' : '$v $unit';
  }

  final size = [
    part('length'),
    part('wide'),
    part('height'),
  ].where((e) => e.isNotEmpty).join(' × ');
  final weight = part('weight');
  return [size, weight].where((e) => e.isNotEmpty).join(' / ');
}

/// 設備(マスタ。`item`・`locations` を持つ Map)の、品目名・部署・場所の表示値。
Map<String, String> equipmentDisplayValues(Object? equipment, String prefix) {
  final itemLabels = at(equipment, ['item', 'labels']);
  final deptLabels = at(equipment, ['locations', 'department', 'labels']);
  final locLabels = at(equipment, ['locations', 'labels']);
  return {
    '${prefix}name': appellationName(itemLabels),
    '${prefix}pronunciation': appellationPronunciation(itemLabels),
    '${prefix}department_name': appellationName(deptLabels),
    '${prefix}department_pronunciation': appellationPronunciation(deptLabels),
    '${prefix}location_name': appellationName(locLabels),
    '${prefix}location_pronunciation': appellationPronunciation(locLabels),
  };
}
