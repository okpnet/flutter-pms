import 'package:flutter_test/flutter_test.dart';
import 'package:organization/organization_api.dart';

Map<String, dynamic> _cap(String name, String value) => {
  'value': value,
  'capability': {
    'code': name,
    'labels': {
      'sharedDictionaryBySharedDictionaryNameId': {
        'value': {
          'nodes': [
            {'dictionaryValue': name},
          ],
        },
      },
    },
  },
};

void main() {
  test('担当者の力量: 軸が 3 未満の担当者は除く・名称が無ければコード', () {
    final panels = staffCapabilityPanels([
      {
        'code': 'S1',
        'labels': {
          'sharedDictionaryBySharedDictionaryNameId': {
            'value': {
              'nodes': [
                {'dictionaryValue': '田中'},
              ],
            },
          },
        },
        'capabilitys': {
          'nodes': [_cap('溶接', '3'), _cap('組立', '4.5'), _cap('検査', '')],
        },
      },
      {
        'code': 'S2',
        'capabilitys': {
          'nodes': [_cap('溶接', '3'), _cap('組立', '4')],
        },
      },
      {
        'code': 'S3',
        'capabilitys': {
          'nodes': [_cap('a', '1'), _cap('b', '2'), _cap('c', '3')],
        },
      },
    ], seriesLabel: '力量');
    expect(panels.length, 2);
    expect(panels[0].subtitle, '田中');
    expect(panels[0].axes, ['溶接', '組立', '検査']);
    expect(panels[0].series.single.values, [3, 4.5, 0]);
    expect(panels[1].subtitle, 'S3');
  });
}
