import 'package:gql/ast.dart' show DocumentNode;
import 'package:dashboard_container/dashboard_container_api.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:graphql/client.dart';
import 'package:organization_model/organization_model.dart';

String _dictionary(Object? appellation, String key) {
  if (appellation is! Map) return '';
  final dictionary = appellation[key];
  if (dictionary is! Map) return '';
  final nodes = (dictionary['value'] as Map?)?['nodes'];
  if (nodes is! List || nodes.isEmpty) return '';
  return '${(nodes.first as Map)['dictionaryValue'] ?? ''}';
}

/// 担当者の力量のレーダーを作る(純粋な関数)。
///
/// [staffs] は `StaffCapabilityPage` の `allInfoStaffs.nodes`(Map)。担当者 1 人 = 1 枚のレーダー、
/// 軸 = その担当者が持つ力量の名称、値 = 力量の値(`value`)。軸が 3 つ未満の担当者は描けないため除く。
/// 名称が無い担当者・力量は、コードで補う。表示する枚数は [maxPanels] まで。
List<RadarData> staffCapabilityPanels(
  List<Map<dynamic, dynamic>> staffs, {
  required String seriesLabel,
  int maxPanels = 12,
}) {
  final panels = <RadarData>[];
  for (final staff in staffs) {
    final capabilities =
        ((staff['capabilitys'] as Map?)?['nodes'] as List? ?? const [])
            .whereType<Map>();
    final axes = <String>[];
    final values = <double>[];
    for (final c in capabilities) {
      final capability = c['capability'];
      if (capability is! Map) continue;
      var name = _dictionary(
        capability['labels'],
        'sharedDictionaryBySharedDictionaryNameId',
      );
      if (name.isEmpty) name = '${capability['code'] ?? ''}';
      axes.add(name);
      values.add(graphNum('${c['value'] ?? ''}'));
    }
    if (axes.length < 3) continue;
    var title = _dictionary(
      staff['labels'],
      'sharedDictionaryBySharedDictionaryNameId',
    );
    if (title.isEmpty) title = '${staff['code'] ?? ''}';
    panels.add(
      RadarData(
        axes: axes,
        series: [GraphSeries(label: seriesLabel, values: values)],
        subtitle: title,
      ),
    );
    if (panels.length >= maxPanels) break;
  }
  return panels;
}

/// 担当者の力量のレーダー(元)。日付で絞らない(範囲は使わない)。名称は使用言語 [locale] で引く。
class StaffCapabilityGraphSource implements IGraphSource {
  StaffCapabilityGraphSource(this.client, this.locale, {this.maxPanels = 12});

  final GraphQLClient client;
  final GraphLocale locale;
  final int maxPanels;

  @override
  String get key => 'staffCapability';

  @override
  String get label => locale.pick(ja: '担当者の力量', en: 'Staff capability');

  @override
  GraphKind get kind => GraphKind.radar;

  Future<Map<String, dynamic>> _run(
    DocumentNode document,
    Map<String, dynamic> variables,
  ) async {
    final result = await client.query(
      QueryOptions(
        document: document,
        variables: variables,
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    final exception = result.exception;
    if (exception != null) throw exception;
    return result.data ?? const {};
  }

  Future<String> _languageId() async {
    final data = await _run(documentNodeQueryApprovalDefaultsLanguagePageRead, {
      'first': 50,
    });
    final nodes =
        (data['allSharedLanguageCodes'] as Map?)?['nodes'] as List? ?? const [];
    for (final n in nodes.whereType<Map>()) {
      if ('${n['code']}'.toLowerCase() == locale.languageCode.toLowerCase()) {
        return '${n['sharedLanguageCodeId']}';
      }
    }
    throw StateError('言語コード ${locale.languageCode} が見つかりません');
  }

  @override
  Future<GraphContent> load(GraphPeriod period) async {
    final data = await _run(documentNodeQueryStaffCapabilityPageRead, {
      'first': maxPanels * 3,
      'languageCodeId': await _languageId(),
    });
    final nodes =
        (data['allInfoStaffs'] as Map?)?['nodes'] as List? ?? const [];
    return RadarContent(
      panels: staffCapabilityPanels(
        [...nodes.whereType<Map>()],
        seriesLabel: locale.pick(ja: '力量', en: 'Capability'),
        maxPanels: maxPanels,
      ),
    );
  }
}

/// アプリが `graphSourcesProvider` へ差し込む、組織のグラフの元(担当者の力量)。
List<IGraphSource> organizationGraphSources(
  GraphQLClient client,
  GraphLocale locale,
) => [StaffCapabilityGraphSource(client, locale)];
