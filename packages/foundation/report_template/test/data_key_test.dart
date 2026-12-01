// データのキー(画面が渡す変数名)・「利用できるキー」のファイル・キーの検査。
import 'dart:convert';

import 'package:report_template/report_template.dart';
import 'package:test/test.dart';

const _keys = [
  DataKey(path: 'supplier', label: '発注先'),
  DataKey(path: 'amount', label: '発注金額', kind: DataKeyKind.number),
  DataKey(
    path: 'purdetail',
    label: '発注明細',
    kind: DataKeyKind.list,
    children: [
      DataKey(path: 'item', label: '品目'),
      DataKey(path: 'quantity', label: '数量', kind: DataKeyKind.number),
    ],
  ),
];

ReportTemplate _template({String binding = 'supplier', String rows = 'purdetail', String col = 'item'}) =>
    ReportTemplate(
      name: 't',
      dataKeys: _keys,
      elements: [
        ReportElement(id: 'e1', kind: ElementKind.field, binding: binding, x: 10, y: 10, w: 50, h: 8),
        ReportElement(
          id: 'e2',
          kind: ElementKind.table,
          rowsBinding: rows,
          x: 10,
          y: 30,
          w: 100,
          h: 100,
          columns: [TableColumn(field: col, labelKey: 'c')],
        ),
      ],
    );

void main() {
  test('キーは JSON に保存・復元できる(帳票に持つ。空のときは書かない)', () {
    final t = _template();
    final json = jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>;
    expect(json['dataKeys'], isA<List<Object?>>());
    final back = ReportTemplate.fromJson(json);
    expect(back.dataKeys.map((k) => k.path), ['supplier', 'amount', 'purdetail']);
    expect(back.dataKeys.last.children.map((k) => k.path), ['item', 'quantity']);
    expect(back.dataKeys[1].kind, DataKeyKind.number);
    expect(const ReportTemplate().toJson().containsKey('dataKeys'), isFalse);
  });

  test('「利用できるキー」のファイル: キー + 確認用のデータ。形の違う項目は読み飛ばす', () {
    final file = DataKeyCatalog(keys: _keys, sampleData: const {'supplier': 'ABC 商事'});
    final back = DataKeyCatalog.fromJson(jsonDecode(jsonEncode(file.toJson())) as Map<String, Object?>);
    expect(back.keys, hasLength(3));
    expect(back.sampleData['supplier'], 'ABC 商事');
    final broken = DataKeyCatalog.fromJson({'dataKeys': [1, 'x', {'path': 'a', 'kind': '???'}], 'sampleData': 5});
    expect(broken.keys.single.path, 'a');
    expect(broken.keys.single.kind, DataKeyKind.text);
    expect(broken.sampleData, isEmpty);
  });

  test('キー一覧の補助: 値に使えるもの・表の行に使えるもの・行の列', () {
    expect(DataKey.scalars(_keys).map((k) => k.path), ['supplier', 'amount']);
    expect(DataKey.lists(_keys).map((k) => k.path), ['purdetail']);
    expect(DataKey.columnsOf(_keys, 'purdetail').map((k) => k.path), ['item', 'quantity']);
    expect(DataKey.columnsOf(_keys, 'nothing'), isEmpty);
  });

  test('検査: キーの一覧に無い値のパス・表の行・列は unknownKey。一覧にあれば問題なし', () {
    List<ReportProblem> unknown(ReportTemplate t) => [
      for (final p in const ReportValidator().validate(t, checkSampleData: false))
        if (p.kind == ReportProblemKind.unknownKey) p,
    ];
    expect(unknown(_template()), isEmpty);
    expect(unknown(_template(binding: 'suplier')).single.detail, 'suplier');
    expect(unknown(_template(rows: 'details')).single.detail, 'details');
    expect(unknown(_template(col: 'itm')).single.detail, 'purdetail.itm');
    // 配列の中の位置・入れ子のパスは、先頭のキーで見る
    expect(unknown(_template(binding: 'supplier.name')), isEmpty);
    // キーを決めていない帳票は、検査しない
    expect(
      const ReportValidator()
          .validate(
            ReportTemplate(
              elements: [ReportElement(id: 'e1', kind: ElementKind.field, binding: 'free', x: 10, y: 10, w: 50, h: 8)],
            ),
            checkSampleData: false,
          )
          .where((p) => p.kind == ReportProblemKind.unknownKey),
      isEmpty,
    );
  });
}
