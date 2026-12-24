import 'package:graphql/client.dart';

/// 名称を引く言語(`ja`)の言語コード ID。最初の 1 回だけ問い合わせる。
///
/// 名称(呼称)の言語別の値は、言語コードの ID で絞って読む(DB の言語コードの `code` は大文字小文字を区別せずに探す)。
class LanguageCodeResolver {
  LanguageCodeResolver(this._client, {this.code = 'ja'});

  final GraphQLClient _client;

  /// 引く言語のコード。
  final String code;
  Future<String>? _id;

  /// 言語コードの ID。
  Future<String> get id => _id ??= _load();

  Future<String> _load() async {
    final result = await _client.query(
      QueryOptions(
        document: gql(
          'query { allSharedLanguageCodes(first: 50, filter: {remove: {equalTo: false}}) { nodes { sharedLanguageCodeId code } } }',
        ),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final e = result.exception;
    if (e != null) throw e;
    final nodes =
        (result.data?['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ??
        const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == code.toLowerCase()) {
        return n['sharedLanguageCodeId'] as String;
      }
    }
    throw StateError('言語コード $code が見つかりません');
  }
}

/// 名称の読み込み(`labels`)の JSON から、名称の文字を取り出す。無いときは空。
///
/// 形は、読み込みの定義の `AppellationLabelsReadFields`(呼称 → 辞書 → 言語別の値)。
String dictionaryNameOf(Object? labels) {
  final nodes =
      (((labels as Map?)?['sharedDictionaryBySharedDictionaryNameId']
                  as Map?)?['value']
              as Map?)?['nodes']
          as List?;
  if (nodes == null || nodes.isEmpty) return '';
  final v = (nodes.first as Map)['dictionaryValue'];
  return v == null ? '' : '$v';
}
