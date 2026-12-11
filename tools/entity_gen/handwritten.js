/* 手書きの画面(会社情報・資源)の実体。tools/open-design/data.js と data.extra.js の値から作る。
   形式は gen.js の内部形式: { key, label, project, owner?, isTree?, fields, rows }
     fields: { key, label, kind(text|multiline|number|date|choice|reference), required, options?, ref? }
     rows  : { legacy, parent?, values } (values の参照は参照先の legacy ID) */
'use strict';

const YN = ['はい', 'いいえ'];

/** 項目: f(key, label, kind, opts) */
const f = (key, label, kind = 'text', o = {}) => ({
  key,
  label,
  kind,
  required: o.req !== false,
  options: o.options,
  ref: o.ref,
  picker: o.picker,
  inList: o.inList,
  readOnly: o.readOnly,
});
/** 参照先から引いた表示専用の項目(読み取り専用。GraphQL 版は読み込みの入れ子から、サンプルは参照先から作る) */
const ro = (key, label) => f(key, label, 'text', { req: false, readOnly: true });

/** 住所(info_address の列。名称は DB のコメント): 国・郵便番号・住所1・住所2・建物・電話番号・FAX。
 *  住所1・住所2・建物は、呼称(多言語の辞書)。住所1 = 都道府県と市区町村(例 東京都千代田区)、住所2 = 町名・番地・号(例 千代田1-1-1)として使う。 */
const addressFields = () => [
  f('country_code_2', '国', 'text', { req: false, inList: false }),
  f('zip_code', '郵便番号', 'text', { req: false }),
  f('address1', '住所1', 'text', { req: false }),
  f('address2', '住所2', 'text', { req: false }),
  f('building', '建物', 'text', { req: false, inList: false }),
  f('phone', '電話番号', 'text', { req: false, inList: false }),
  f('fax_number', 'FAX', 'text', { req: false, inList: false }),
];
/** 1つの文字列の住所を、上の項目に分ける(画面案のサンプル用)。住所1 = 都道府県 + 市区町村、住所2 = 残り。 */
const splitAddress = (text = '', tel = '', fax = '') => {
  let rest = String(text ?? '').trim();
  const zip = rest.match(/〒?\s*(\d{3}-?\d{4})/);
  if (zip) rest = rest.replace(zip[0], '').trim();
  const pref = rest.match(/^(北海道|東京都|(?:京都|大阪)府|.{2,3}県)/);
  if (pref) rest = rest.slice(pref[0].length).trim();
  const city = rest.match(/^(.+?市(?:[^市区町村]+?区)?|.+?[区町村郡])/);
  if (city) rest = rest.slice(city[0].length).trim();
  return {
    country_code_2: 'JP',
    zip_code: zip ? zip[1] : '',
    address1: `${pref ? pref[0] : ''}${city ? city[0] : ''}`,
    address2: rest,
    building: '',
    phone: tel,
    fax_number: fax,
  };
};

module.exports = function build(D, X) {
  const rd = (name) => X.reading?.[name] ?? '';
  /** 画面案の式(例「値 >= 10」「0.5 〜 1.0」)を条件の JSON にする。読み取れないときは「= 式の文字列」。 */
  const condOf = (expr = '') => {
    const t = String(expr).trim();
    const m = t.match(/(>=|<=|≠|!=|=|>|<|≥|≦|≧|≤)\s*(-?[\d.]+)/);
    const OP = { '!=': '≠', '≥': '>=', '≦': '<=', '≧': '>=', '≤': '<=' };
    if (m) return JSON.stringify({ operator: OP[m[1]] ?? m[1], value: m[2] });
    const r = t.match(/(-?[\d.]+)\s*[〜~-]\s*(-?[\d.]+)/);
    if (r) return JSON.stringify({ operator: 'between', value: [r[1], r[2]] });
    return JSON.stringify({ operator: '=', value: t });
  };
  const seq = (pfx, i, w = 3) => `${pfx}${String(i + 1).padStart(w, '0')}`;
  const row = (legacy, values, parent = null) => ({ legacy, parent, values });
  const out = [];

  /* ---------------------------------------------------------------- organization */
  const bySiteName = Object.fromEntries(D.sites.map((s) => [s.name, s.id]));
  const EMP_DEPT = { 'E-0012': 'd2', 'E-0034': 'd11', 'E-0101': 'd4', 'E-0145': 'd5', 'P-0207': 'd4', 'E-0233': 'd5', 'P-0251': 'd5', 'D-0318': 'd6', 'E-0402': 'd13', 'D-0419': 'd14', 'E-0467': 'd9', 'P-0503': 'd10' };
  const DEPT_OFFICE = { d1: 'hq', d2: 'hq', d3: 'kt', d4: 'kt', d5: 'kt', d6: 'kt', d7: 'kt', d8: 'hq', d9: 'hq', d10: 'hq', d11: 'hq', d12: 'ch', d13: 'ch', d14: 'ch' };
  const C = { ...D.company, ...(X.company ?? {}) };

  out.push({
    key: 'company', label: '会社情報', project: 'organization',
    fields: [f('name', '会社名'), f('pronunciation', '会社名の読み', 'text', { req: false }), f('nickname', '略称', 'text', { req: false }), f('ceo', '代表者名'), f('web_page', 'ホームページ', 'text', { req: false }), ...addressFields(), f('remarks', '備考', 'multiline', { req: false })],
    rows: [row('company1', { name: C.name, pronunciation: C.pronunciation ?? '', nickname: C.nickname ?? '', ceo: C.ceo, web_page: C.web_page ?? '', ...splitAddress(C.address, C.tel ?? '', C.fax ?? ''), remarks: C.remarks ?? '' })],
  });
  out.push({
    key: 'provision', label: '提供', project: 'organization', owner: 'company', inlineInOwner: false,
    fields: [f('kind', '種別', 'choice', { options: ['製品', 'サービス'] }), f('code', '提供コード'), f('name', '名称'), f('detail', '詳細', 'multiline')],
    rows: D.offerings.map((o, i) => row(`provision${i + 1}`, { kind: o.kind, code: seq('PV-', i), name: o.name, detail: o.desc }, 'company1')),
  });
  out.push({
    key: 'position', label: '役割(役職)', project: 'organization', owner: 'company', inlineInOwner: false,
    fields: [f('name', '役割名称'), f('pronunciation', '読み', 'text', { req: false }), f('priority', '順位', 'number'), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.positions.map((p, i) => row(p.id, { name: p.name, pronunciation: rd(p.name), priority: String(i + 1), remarks: p.desc }, 'company1')),
  });
  out.push({
    key: 'assignment', label: '割当', project: 'organization', owner: 'position',
    fields: [f('staff', '担当者', 'reference', { ref: 'staff' }), f('enable', '有効', 'choice', { options: YN }), f('priority', '優先順位', 'number', { req: false }), f('office', '事業所', 'reference', { ref: 'site', req: false }), f('department', '部署', 'reference', { ref: 'department', req: false })],
    rows: D.assignments.map((a, i) => row(a.id, { staff: a.emp, enable: 'はい', priority: String(i + 1), office: '', department: '' }, a.pos)),
  });
  out.push({
    key: 'site', label: '事業所', project: 'organization',
    fields: [f('code', '事業所コード'), f('name', '事業所名称'), f('pronunciation', '読み', 'text', { req: false }), f('nickname', '略称', 'text', { req: false, inList: false }), ...addressFields()],
    rows: D.sites.map((s) => row(s.id, { code: (X.siteCode?.[s.id] ?? ['', ''])[0] || s.id.toUpperCase(), name: s.name, pronunciation: (X.siteCode?.[s.id] ?? ['', ''])[1], nickname: '', ...splitAddress(s.address) })),
  });
  out.push({
    key: 'deptkind', label: '部署区分', project: 'organization',
    fields: [f('name', '区分名'), f('detail', '区分詳細', 'multiline', { req: false })],
    rows: D.deptKinds.map((k) => row(k.id, { name: k.name, detail: '' })),
  });
  out.push({
    key: 'department', label: '部署', project: 'organization', isTree: true, treeTitle: ['code', 'name'], treeTags: 'departmentkind',
    fields: [f('code', '組織コード'), f('name', '組織名称'), f('pronunciation', '読み', 'text', { req: false }), f('nickname', '略称', 'text', { req: false }), f('site', '事業所', 'reference', { ref: 'site', req: false })],
    rows: D.departments.map((d, i) => row(d.id, { code: seq('DP', i), name: d.name, pronunciation: rd(d.name), nickname: '', site: DEPT_OFFICE[d.id] ?? '' }, d.parent)),
  });
  out.push({
    key: 'departmentkind', label: '部署区分の割当', project: 'organization', owner: 'department',
    fields: [f('kind', '部署区分', 'reference', { ref: 'deptkind' })],
    rows: D.departments.flatMap((d) => (d.kinds ?? []).map((k, i) => row(`${d.id}-${k}`, { kind: k }, d.id))),
  });
  out.push({
    key: 'staff', label: '作業者', project: 'organization',
    fields: [f('no', '担当者コード'), f('name', '名前'), f('pronunciation', '読み', 'text', { req: false }), f('sex', '性別', 'choice', { options: ['男性', '女性', 'その他'], req: false }), f('phone', '電話', 'text', { req: false }), f('private_phone', '緊急電話', 'text', { req: false }), f('symbol', '記号', 'text', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.employees.map((e) => row(e.no, { no: e.no, name: e.name, pronunciation: rd(e.name), sex: '', phone: '', private_phone: '', symbol: '', remarks: '' })),
  });

  // 担当者のアイコン(info_staff_icon)。ファイルのバイナリは PocketBase にあり、DB は trans_file に名前・種類だけを持つ
  out.push({
    key: 'stafficon', label: '担当者のアイコン', project: 'organization', owner: 'staff',
    fields: [f('name', '名称'), f('file', 'アイコン', 'file'), f('remarks', '備考', 'multiline', { req: false })],
    rows: [row('si1', { name: '顔写真', file: JSON.stringify({ id: 'si-file-1', name: 'face.png', mediaType: 'image/png' }), remarks: '' }, D.employees[0].no)],
  });

  /* 力量・資格のマスタ(資源)と、作業者が持つ分(組織) */
  const capNames = [...new Set(D.capabilities.map((c) => c.name))];
  if (!capNames.includes('溶接（TIG）')) capNames.push('溶接（TIG）');
  const licNames = [...new Set(D.licenses.map((l) => l.name))];
  if (!licNames.includes('アーク溶接等の業務特別教育')) licNames.push('アーク溶接等の業務特別教育');
  const capId = (n) => `ci${capNames.indexOf(n) + 1}`;
  const licId = (n) => `li${licNames.indexOf(n) + 1}`;

  out.push({
    key: 'staffcapability', label: '作業者の力量', project: 'organization', owner: 'staff',
    fields: [f('capability', '力量', 'reference', { ref: 'capability' }), f('value', '値', 'number'), f('stop', '停止', 'choice', { options: YN })],
    rows: D.capabilities.map((c) => row(c.id, { capability: capId(c.name), value: String({ '見習い': 1, '一人で作業可': 2, '他者の指導可': 3 }[c.level] ?? 2), stop: 'いいえ' }, c.staff)),
  });
  out.push({
    key: 'stafflicense', label: '作業者の資格', project: 'organization', owner: 'staff',
    fields: [f('license', '資格', 'reference', { ref: 'license' }), f('number', '資格番号', 'text', { req: false }), f('acquired', '適用開始', 'date'), f('expires', '適用終了', 'date', { req: false }), f('abeyance', '保留(停止)', 'choice', { options: YN }), f('abeyance_at', '保留日', 'date', { req: false }), f('revocation', '取り消し', 'choice', { options: YN }), f('revocation_at', '取り消し日', 'date', { req: false })],
    rows: D.licenses.map((l) => row(l.id, { license: licId(l.name), number: l.number ?? '', acquired: l.acquired, expires: l.expires ?? '', abeyance: 'いいえ', abeyance_at: '', revocation: 'いいえ', revocation_at: '' }, l.staff)),
  });

  out.push({
    key: 'approvalpattern', label: '承認パターン', project: 'organization',
    // 承認の段(部署・役職・順位。ドラッグで並べ替え)は専用の画面で編集する(機能が処理する操作。target は空)
    actions: [{ key: 'steps', label: '承認の段', target: '', params: {} }],
    fields: [f('name', 'パターン名称'), f('pronunciation', '読み', 'text', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.apPatterns.map((p) => row(p.id, { name: p.name, pronunciation: rd(p.name), remarks: p.desc })),
  });

  // 承認の範囲(DB の mstr_approval_scope_pattern): 承認パターンを、どのアクセスパスの承認に使うか(承認パターン × アクセスパス承認情報)。
  // 画面案の段階・承認する役職・対象の組織・配下を含むか、は DB に列が無いため持たない(DB を優先)。
  out.push({
    key: 'accesspathapproval', label: 'アクセスパスの承認', project: 'organization',
    fields: [f('name', '名称'), f('access_path', 'アクセスパス', 'reference', { ref: 'accesspath' }), f('remarks', '備考', 'multiline', { req: false })],
    rows: [row('apa1', { name: '受注の承認', access_path: 'accesspath1', remarks: '' }), row('apa2', { name: '発注の承認', access_path: 'accesspath2', remarks: '' })],
  });
  out.push({
    key: 'approvalscope', label: '承認の範囲', project: 'organization', owner: 'approvalpattern',
    fields: [f('access_path_approval', 'アクセスパスの承認', 'reference', { ref: 'accesspathapproval' }), f('remarks', '備考', 'multiline', { req: false })],
    rows: (D.apPatterns.slice(0, 2)).map((p, i) => row('asp' + (i + 1), { access_path_approval: 'apa' + (i + 1), remarks: '' }, p.id)),
  });

  /* ---------------------------------------------------------------- resource */
  out.push({
    key: 'capability', label: '力量', project: 'resource',
    fields: [f('code', '力量コード'), f('name', '力量名称'), f('pronunciation', '読み', 'text', { req: false }), f('detail', '詳細', 'multiline', { req: false }), f('reference_value', '基準', 'number'), f('max', '最大', 'number', { req: false }), f('min', '最小', 'number', { req: false }), f('step', '刻み', 'number', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: capNames.map((n, i) => row(`ci${i + 1}`, { code: seq('CAP-', i), name: n, pronunciation: rd(n), detail: '', reference_value: X.capScale?.reference_value ?? '2', max: X.capScale?.max ?? '3', min: X.capScale?.min ?? '1', step: X.capScale?.step ?? '1', remarks: '' })),
  });
  out.push({
    key: 'license', label: '資格', project: 'resource',
    fields: [f('code', '資格コード'), f('name', '資格名称'), f('pronunciation', '読み', 'text', { req: false }), f('detail', '詳細', 'multiline', { req: false }), f('public_license', '公的', 'choice', { options: YN }), f('customer_license', '顧客', 'choice', { options: YN }), f('organization_license', '内部', 'choice', { options: YN }), f('remarks', '備考', 'multiline', { req: false })],
    rows: licNames.map((n, i) => {
      const k = X.licKind?.[n] ?? [0, 0, 0];
      return row(`li${i + 1}`, { code: seq('LIC-', i), name: n, pronunciation: rd(n), detail: '', public_license: YN[1 - k[0]], customer_license: YN[1 - k[1]], organization_license: YN[1 - k[2]], remarks: '' });
    }),
  });
  out.push({
    key: 'location', label: '場所', project: 'resource', isTree: true,
    fields: [f('code', '場所コード'), f('control_code', '管理コード', 'text', { req: false }), f('name', '場所名称'), f('pronunciation', '読み', 'text', { req: false }), ro('department_name', '部署名'), ro('department_pronunciation', '部署名(読み)'), ro('office_name', '事業所名'), f('use', '使用', 'choice', { options: ['使用中', '使用停止'] }), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.locations.map((l, i) => row(l.id, { code: seq('LC-', i), control_code: '', name: l.name, pronunciation: rd(l.name), department_name: '', department_pronunciation: '', office_name: '', use: '使用中', remarks: l.desc ?? '' }, l.parent)),
  });
  out.push({
    key: 'equipmentcategory', label: '設備分類', project: 'resource',
    fields: [f('code', '分類コード'), f('name', '分類名称'), f('pronunciation', '読み', 'text', { req: false }), f('start', '適用開始', 'date', { req: false }), f('end', '適用終了', 'date', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.eqCats.map((c, i) => row(c.id, { code: seq('EC-', i), name: c.name, pronunciation: rd(c.name), start: '', end: '', remarks: c.desc ?? '' })),
  });
  out.push({
    key: 'equipment', label: '設備', project: 'resource',
    fields: [f('code', '設備コード'), f('control_code', '管理コード', 'text', { req: false }), f('label_code', '表示コード', 'text', { req: false }), f('item', '品目(設備名)', 'reference', { ref: 'item', picker: true }), ro('item_name', '品目名'), ro('item_pronunciation', '品目名(読み)'), ro('envelope', '占有範囲'), f('category', '設備分類', 'reference', { ref: 'equipmentcategory' }), f('location', '場所', 'reference', { ref: 'location' })],
    rows: D.equipments.map((e, i) => row(e.id, { code: e.code, control_code: '', label_code: '', item: `item${(i % 5) + 1}`, item_name: '', item_pronunciation: '', envelope: '', category: e.cat, location: e.loc })),
  });
  out.push({
    key: 'inspectionkind', label: '点検整備区分', project: 'resource',
    fields: [f('code', '区分コード'), f('name', '区分名称'), f('pronunciation', '読み', 'text', { req: false }), f('cycle', '周期の目安', 'choice', { options: ['日', '月', '年'] }), f('remarks', '備考', 'multiline', { req: false })],
    rows: D.inspKinds.map((k, i) => row(k.id, { code: seq('IK-', i), name: k.name, pronunciation: rd(k.name), cycle: k.cycle, remarks: k.desc ?? '' })),
  });
  out.push({
    key: 'inspectionitem', label: '点検整備項目', project: 'resource',
    fields: [f('code', '点検コード'), f('name', '点検名称'), f('pronunciation', '読み', 'text', { req: false }), f('kind', '点検区分', 'reference', { ref: 'inspectionkind' })],
    rows: D.inspItems.map((it, i) => row(it.id, { code: seq('II-', i), name: it.name, pronunciation: rd(it.name), kind: it.kind })),
  });
  out.push({
    key: 'inspectionformula', label: '点検整備算式', project: 'resource', owner: 'inspectionitem',
    fields: [f('expr', '式', 'condition')],
    rows: D.inspFormulas.map((m) => row(m.id, { expr: condOf(m.expr) }, m.item)),
  });
  const equipName = Object.fromEntries(D.equipments.map((e) => [e.id, e.name]));
  const kindName = Object.fromEntries(D.inspKinds.map((k) => [k.id, k.name]));
  out.push({
    key: 'inspectionoperation', label: '設備点検整備運用', project: 'resource',
    fields: [f('code', '運用コード'), f('name', '運用名称'), f('equipment', '設備', 'reference', { ref: 'equipment' }), ro('equipment_name', '設備名'), ro('equipment_pronunciation', '設備名(読み)'), ro('equipment_department_name', '設備の部署名'), ro('equipment_department_pronunciation', '設備の部署名(読み)'), f('kind', '点検整備区分', 'reference', { ref: 'inspectionkind' })],
    rows: D.inspOps.map((o, i) => row(o.id, { code: seq('IO-', i), name: `${equipName[o.equip] ?? ''} ${kindName[o.kind] ?? ''}`.trim(), equipment: o.equip, equipment_name: equipName[o.equip] ?? '', equipment_pronunciation: '', equipment_department_name: '', equipment_department_pronunciation: '', kind: o.kind })),
  });
  out.push({
    key: 'operationline', label: '運用明細', project: 'resource', owner: 'inspectionoperation',
    fields: [f('item', '点検整備', 'reference', { ref: 'inspectionitem' }), f('seq', '順', 'number'), f('role', '担当の役職', 'text', { req: false })],
    rows: D.inspLines.map((l) => row(l.id, { item: l.item, seq: String(l.seq), role: l.role ?? '' }, l.op)),
  });
  out.push({
    key: 'inspectionschedule', label: '点検予定', project: 'resource',
    fields: [f('code', '管理コード'), f('name', '予定名称'), f('operation', '点検整備運用', 'reference', { ref: 'inspectionoperation' }), ro('equipment_code', '設備コード'), ro('equipment_name', '設備名'), ro('equipment_pronunciation', '設備名(読み)'), ro('equipment_department_name', '設備の部署名'), ro('equipment_department_pronunciation', '設備の部署名(読み)'), ro('equipment_location_name', '設備の場所名'), ro('equipment_location_pronunciation', '設備の場所名(読み)')],
    rows: D.inspSchs.map((s, i) => row(s.id, { code: seq('IS-', i), name: `${s.month} 点検`, operation: s.op, equipment_code: '', equipment_name: '', equipment_pronunciation: '', equipment_department_name: '', equipment_department_pronunciation: '', equipment_location_name: '', equipment_location_pronunciation: '' })),
  });
  out.push({
    key: 'scheduledetail', label: '予定明細', project: 'resource', owner: 'inspectionschedule',
    fields: [f('item', '点検整備項目', 'reference', { ref: 'inspectionitem' }), f('start', '開始予定日', 'date'), f('end', '終了予定日', 'date', { req: false }), f('staff', '担当者', 'reference', { ref: 'staff' })],
    rows: D.inspSchDets.map((d) => row(d.id, { item: d.item, start: d.date, end: '', staff: d.staff }, d.sch)),
  });
  out.push({
    key: 'inspectionresult', label: '点検実施', project: 'resource', owner: 'scheduledetail',
    fields: [f('date', '実施日', 'date'), f('staff', '実施者', 'reference', { ref: 'staff' }), f('result', '結果', 'choice', { options: ['合格', '不合格', '要再点検'] }), f('value', '測定値・所見', 'multiline', { req: false }), f('note', '備考', 'multiline', { req: false })],
    rows: D.inspRecs.map((r) => row(r.id, { date: r.date, staff: r.staff, result: r.result, value: r.value ?? '', note: r.note ?? '' }, r.det)),
  });
  out.push({
    key: 'inspectionfile', label: 'ファイル', project: 'resource', owner: 'inspectionresult',
    // ファイルの実体は PocketBase にあり、DB は ID だけを持つ。値は {id, name, mediaType} の JSON(entity_screens の EntityFile)
    fields: [f('file', 'ファイル', 'file'), f('regdate', '登録日', 'date')],
    rows: D.inspFiles.map((x) => row(x.id, { file: JSON.stringify({ id: x.id, name: x.fname, mediaType: x.ftype === '写真' ? 'image/jpeg' : 'application/pdf' }), regdate: x.regdate }, x.rec)),
  });

  // 設備タグ(mstr_equipment_tag)。ファイルのバイナリは PocketBase にあり、DB は trans_file に名前・種類だけを持つ
  out.push({
    key: 'equiptag', label: '設備タグ', project: 'resource',
    fields: [f('name', '名称'), f('file', 'タグ(ファイル)', 'file'), f('remarks', '備考', 'multiline', { req: false })],
    rows: [
      row('et1', { name: '設備銘板', file: JSON.stringify({ id: 'et-file-1', name: 'nameplate.png', mediaType: 'image/png' }), remarks: '' }),
      row('et2', { name: '点検用 QR', file: JSON.stringify({ id: 'et-file-2', name: 'qr.pdf', mediaType: 'application/pdf' }), remarks: '' }),
    ],
  });

  // 稼働カレンダー(mstr_work_calendar。設備が空の日は全体の稼働日)。画面案に無く、DB の変更で増えた(20261031_0001 の採択)
  out.push({
    key: 'workcalendar', label: '稼働カレンダー', project: 'resource',
    fields: [f('work_date', '稼働日', 'date'), f('equipment', '設備', 'reference', { ref: 'equipment', req: false }), f('start_time', '開始時刻'), f('work_interval', '稼働時間（HH:MM）'), f('holiday', '休業日', 'flag', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: [
      row('wc1', { work_date: '2026-11-02', equipment: '', start_time: '08:30', work_interval: '08:00', holiday: '', remarks: '' }),
      row('wc2', { work_date: '2026-11-03', equipment: '', start_time: '08:30', work_interval: '08:00', holiday: '1', remarks: '文化の日' }),
      row('wc3', { work_date: '2026-11-04', equipment: D.equipments[0].id, start_time: '08:30', work_interval: '10:00', holiday: '', remarks: '' }),
    ],
  });

  // 配送区分(mstr_shipping_kind)。コード・名称・読み・略称は DB の列(名称・読み・略称は多言語の辞書の日本語)。営業と購買の両方のメニューに出る
  out.push({
    key: 'shipkind', label: '配送区分台帳', project: 'shared_master',
    fields: [f('code', '配送区分コード'), f('name', '配送区分名称'), f('pronunciation', '読み', 'text', { req: false }), f('nickname', '略称', 'text', { req: false }), f('remarks', '備考', 'multiline', { req: false })],
    rows: [
      row('shipkind1', { code: 'S01', name: '通常便', pronunciation: 'つうじょうびん', nickname: '通常', remarks: '' }),
      row('shipkind2', { code: 'S02', name: '特急便', pronunciation: 'とっきゅうびん', nickname: '特急', remarks: '翌日着' }),
      row('shipkind3', { code: 'S03', name: '引取', pronunciation: 'ひきとり', nickname: '引取', remarks: '' }),
    ],
  });

  return out;
};
