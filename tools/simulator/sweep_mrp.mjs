// MRP の優位性の検証: node sweep_mrp.mjs <初期の不良率> <残業ごとの増加量> <不良で再MRP: 1|0> [種の本数=10] [注文の量=1.7] [残業にする納期遅延率=0(1 件でも)] [不良の残業にする納期までの余裕(営業日)=0(いつも)]
import fs from 'node:fs';
import jsyaml from './vendor/js-yaml.mjs';
import { createPair } from './src/engine/index.js';
const [base, inc, mrp, nArg, loadArg, lateArg, slackArg] = process.argv.slice(2).map(Number);
const N = nArg || 10;
const input = jsyaml.load(fs.readFileSync('inputset.yaml', 'utf8'));
const acc = { paper: {}, app: {} };
for (let i = 0; i < N; i++) {
  const cfg = {
    ...input, seed: input.seed + i,
    order: { ...input.order, arrivalLoad: loadArg || 1.7 },
    quality: { ...input.quality, baseDefect: base },
    overtime: { defectMultiple: 0, minutes: 120, defectPerDay: inc, defectCap: 0.03 },
    policy: { mrpOnDefect: mrp === 1, overtimeLateRate: lateArg || 0, defectOvertimeSlackDays: slackArg || 0, overtimeMonthlyCapHours: 40 },
  };
  const p = createPair(cfg);
  for (const k of ['paper', 'app']) {
    const s = p[k];
    while (!s.finished) s.step();
    const u = s.summary(); const M = u.M;
    const r = { rev: u.rev / 1e8, ship: M.shipped, late: (1 - u.otr) * 100, defRate: u.defRate * 100, util: u.util * 100, def: u.def, claims: M.claims, ot: M.otMin / 60 / u.months, lead: u.avgLead, defReMrp: M.defReMrp, mrpErr: M.mrpErrors, skipped: M.defOtSkipped, otNights: M.otDays, remakes: M.remakes };
    for (const x in r) acc[k][x] = (acc[k][x] || 0) + r[x] / N;
  }
}
console.log(JSON.stringify({ base, inc, mrp, N, paper: acc.paper, app: acc.app }));
