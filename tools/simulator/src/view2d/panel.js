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

export function createPanel(el, label) {
  el.innerHTML = `
    <div class="panel-title">${label}</div>
    ${CARDS.map((c) => `<div class="card" data-k="${c.key}"><div class="ct">${c.title}</div><div class="cv">—</div><div class="cs"></div><div class="cd"></div></div>`).join('')}
    <table class="extra"><tbody></tbody></table>`;
  const q = (k) => el.querySelector(`.card[data-k="${k}"]`);
  const tbody = el.querySelector('tbody');
  const set = (k, v, s, d, cls) => {
    const c = q(k);
    c.querySelector('.cv').textContent = v;
    c.querySelector('.cs').textContent = s;
    const dd = c.querySelector('.cd');
    dd.textContent = d || '';
    dd.className = `cd ${cls || ''}`;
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
      const rows = [
        ['受注 / 断り', `${s.accepted} / ${s.rejected}`],
        ['遅延中の注文', `${s.late} 件(遅延 ${s.delayDays} 日目)`],
        ['仕掛(ロット)', `${s.wip}`],
        ['平均リードタイム', `${s.avgLead.toFixed(1)} 日`],
        ['設備稼働率', fmtPct(s.util, 0)],
        ['今の不良の確率', fmtPct4(s.pDefect)],
        ['探した回数', `${s.M.searches}(見つからない ${s.M.lostLots})`],
        ['MRP の誤り', `${s.M.mrpErrors} / ${s.M.mrpRuns}`],
        ['クレーム', `${s.M.claims}`],
        ['故障 / 定期保全', `${s.M.failures} / ${s.M.maints} 回`],
      ];
      tbody.innerHTML = rows.map(([a, b]) => `<tr><th>${a}</th><td>${b}</td></tr>`).join('');
    },
  };
}
