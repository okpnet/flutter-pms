// シナリオの一括検証: node sweep.mjs <初期の不良率> <残業ごとの増加量> <納期遅延率の停止> [種の本数=10] [注文の量=1.7]
import fs from 'node:fs';
import jsyaml from './vendor/js-yaml.mjs';
import { createPair } from './src/engine/index.js';
const [base, inc, gate, nArg, loadArg] = process.argv.slice(2).map(Number);
const N = nArg || 10;
const input = jsyaml.load(fs.readFileSync('inputset.yaml', 'utf8'));
const acc = { paper: {}, app: {} };
for (let i = 0; i < N; i++) {
  const cfg = {
    ...input, seed: input.seed + i,
    order: { ...input.order, arrivalLoad: loadArg || 1.7 },
    quality: { ...input.quality, baseDefect: base },
    overtime: { defectMultiple: 0, minutes: 120, defectPerDay: inc, defectCap: 0.03 },
    policy: { dueExtendMaxDays: 10, saturdayOnLate: true, dropLateRate: gate, overtimeMonthlyCapHours: 40 },
  };
  const p = createPair(cfg);
  for (const k of ['paper', 'app']) {
    const s = p[k];
    while (!s.finished) s.step();
    const u = s.summary(); const M = u.M;
    const r = { rev: u.rev / 1e8, ship: M.shipped, otr: u.otr * 100, util: u.util * 100, def: u.def, claims: M.claims, ot: M.otMin / 60 / u.months, sat: M.satWork, ext: M.extended, dropLate: M.dropLate, lead: u.avgLead, rej: M.rejected };
    for (const x in r) acc[k][x] = (acc[k][x] || 0) + r[x] / N;
  }
}
console.log(JSON.stringify({ base, inc, gate, N, paper: acc.paper, app: acc.app }));
