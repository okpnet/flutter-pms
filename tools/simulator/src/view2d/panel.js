// 右側の指標のパネル(不良率・不良金額・納期遵守率・売上)。

export function fmtYen(v) {
  const a = Math.abs(v);
  if (a >= 1e8) return `${(v / 1e8).toFixed(2)} 億円`;
  if (a >= 1e4) return `${(v / 1e4).toFixed(1)} 万円`;
  return `${Math.round(v).toLocaleString('ja-JP')} 円`;
}
export const fmtPct = (v, d = 1) => (v === null || v === undefined ? '—' : `${(v * 100).toFixed(d)}%`);
const fmtPct4 = (v) => `${(v * 100).toFixed(4)}%`;

const CARDS = [
  { key: 'def', title: '不良率' },
  { key: 'cost', title: '不良金額(概算)' },
  { key: 'otr', title: '納期遵守率' },
  { key: 'rev', title: '売上' },
];

const ROWS = [
  ['accept', '受注 / 断り'], ['late', '遅延中の注文'], ['wip', '仕掛(ロット)'], ['lead', '平均リードタイム'],
  ['util', '設備稼働率'], ['pdef', '今の不良の確率'], ['ot', '残業 月平均'], ['otr', ' ├ 不良率が高い'], ['otl', ' ├ 納期遅延が発生'], ['otd', ' └ 不良が発生'], ['search', '探した回数'],
  ['mrp', 'MRP の誤り'], ['claim', 'クレーム'], ['fail', '故障 / 定期保全'],
];

function put(el, text) {
  if (el._t !== text) {
    el._t = text;
    el.textContent = text;
  }
}

export function createPanel(el, label) {
  el.innerHTML = `
    <div class="panel-title">${label}</div>
    ${CARDS.map((c) => `<div class="card" data-k="${c.key}"><div class="ct">${c.title}</div><div class="cv">—</div><div class="cs"></div><div class="cd"></div></div>`).join('')}
    <table class="extra"><tbody>${ROWS.map(([k, t]) => `<tr><th>${t}</th><td data-r="${k}"></td></tr>`).join('')}</tbody></table>`;
  const card = {};
  for (const c of CARDS) {
    const e = el.querySelector(`.card[data-k="${c.key}"]`);
    card[c.key] = { v: e.querySelector('.cv'), s: e.querySelector('.cs'), d: e.querySelector('.cd') };
  }
  const cell = {};
  for (const [k] of ROWS) cell[k] = el.querySelector(`td[data-r="${k}"]`);
  const set = (k, v, s, d, cls) => {
    const c = card[k];
    put(c.v, v);
    put(c.s, s);
    put(c.d, d || '');
    const name = `cd ${cls || ''}`;
    if (c.d.className !== name) c.d.className = name;
  };
  return {
    update(s, o, other) {
      // other: 相手の summary(差を出す)
      const diff = (mine, theirs, fmt, goodWhenHigher) => {
        if (!other || mine === null || theirs === null) return ['', ''];
        const dlt = mine - theirs;
        if (Math.abs(dlt) < 1e-12) return [`${other.name}との差 0`, ''];
        const good = goodWhenHigher ? dlt > 0 : dlt < 0;
        return [`${other.name}との差 ${dlt > 0 ? '+' : '−'}${fmt(Math.abs(dlt))}`, good ? 'good' : 'bad'];
      };
      const dDef = diff(s.defRate, other?.s.defRate ?? null, fmtPct4, false);
      set('def', fmtPct4(s.defRate), `直近30日 ${fmtPct4(s.defRate30)} ・ 不良 ${s.def} 個(流出 ${s.M.escapedDef} 個)`, dDef[0], dDef[1]);
      const dCost = diff(s.defCost, other?.s.defCost ?? null, fmtYen, false);
      set('cost', fmtYen(s.defCost), `直近30日 ${fmtYen(s.defCost30)}`, dCost[0], dCost[1]);
      const dOtr = diff(s.otr, other?.s.otr ?? null, (x) => `${(x * 100).toFixed(1)}pt`, true);
      set('otr', fmtPct(s.otr), `直近30日 ${fmtPct(s.otr30)} ・ 出荷 ${s.ship} 件`, dOtr[0], dOtr[1]);
      const dRev = diff(s.rev, other?.s.rev ?? null, fmtYen, true);
      set('rev', fmtYen(s.rev), `直近30日 ${fmtYen(s.rev30)}`, dRev[0], dRev[1]);
      put(cell.accept, `${s.accepted} / ${s.rejected}`);
      put(cell.late, `${s.late} 件(遅延 ${s.delayDays} 日目)`);
      put(cell.wip, `${s.wip}`);
      put(cell.lead, `${s.avgLead.toFixed(1)} 日`);
      put(cell.util, fmtPct(s.util, 0));
      put(cell.pdef, fmtPct4(s.pDefect));
      const mo = (x) => (x / s.months).toFixed(1);
      put(cell.ot, `${mo(s.M.otDays)} 日 ・ ${(s.M.otMin / 60 / s.months).toFixed(1)} 時間 /月`);
      put(cell.otr, `${mo(s.M.otDaysRate)} 日(夜)/月`);
      put(cell.otl, `${mo(s.M.otDaysLate)} 日(夜)/月`);
      put(cell.otd, `${mo(s.M.otDaysDefect)} 日(夜)/月`);
      put(cell.search, `${s.M.searches}(見つからない ${s.M.lostLots})`);
      put(cell.mrp, `${s.M.mrpErrors} / ${s.M.mrpRuns}`);
      put(cell.claim, `${s.M.claims}`);
      put(cell.fail, `${s.M.failures} / ${s.M.maints} 回`);
    },
  };
}
