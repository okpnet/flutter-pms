// 画面なしで、複数の種で上下を一括実行し、平均と幅を出す。
// 使い方: node batch.js [種の本数=10] [年数=3] [--out out/結果名] [--input 条件ファイル]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import jsyaml from './vendor/js-yaml.mjs';
import { createPair } from './src/engine/index.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const n = Number(args.find((a) => /^\d+$/.test(a)) || 10);
const years = Number(args.find((a) => /^\d+(\.\d+)?y$/.test(a))?.replace('y', '') || 0);
const outIdx = args.indexOf('--out');
const outName = outIdx >= 0 ? args[outIdx + 1] : null;

const inIdx = args.indexOf('--input');
const inputFile = inIdx >= 0 ? args[inIdx + 1] : 'inputset.yaml'; // 別の条件ファイルを使うとき: --input inputs/load80.yaml
const input = jsyaml.load(fs.readFileSync(path.resolve(here, inputFile), 'utf8'));
if (years) input.period = { ...(input.period || {}), years };

function runOne(seed) {
  const pair = createPair({ ...input, seed });
  const t0 = Date.now();
  for (const sim of [pair.paper, pair.app]) {
    while (!sim.finished) sim.step();
  }
  const res = {};
  for (const k of ['paper', 'app']) {
    const s = pair[k].summary();
    res[k] = {
      売上: s.rev, 出荷: s.ship, 納期遵守率: s.otr, 不良率: s.defRate, 不良個数: s.def, 不良金額: s.defCost,
      受注: s.accepted, 断り: s.rejected, 目標未達で受注: s.acceptedOver, 平均リードタイム日: s.avgLead, 平均遅れ日: s.avgLate,
      設備稼働率: s.util, 探した回数: s.M.searches, 見つからない: s.M.lostLots, MRP誤り: s.M.mrpErrors, クレーム: s.M.claims,
      キャンセル: s.M.canceled, 遅れで取消: s.M.lateCanceled, 休日出勤: s.M.satWork, 納期延長: s.M.extended, 遅延率で停止: s.M.dropLate, 取りこぼし: s.M.dropped, 残業月平均時間: s.M.otMin / 60 / s.months, 故障: s.M.failures, あふれ外注: s.M.outsourced, 人の時間: s.M.pt,
    };
  }
  res.ms = Date.now() - t0;
  return res;
}

const rows = [];
for (let i = 0; i < n; i++) {
  const r = runOne(input.seed + i);
  rows.push(r);
  console.log(
    `種 ${input.seed + i}: 紙 売上 ${(r.paper.売上 / 1e8).toFixed(1)}億 遵守 ${((r.paper.納期遵守率 ?? 0) * 100).toFixed(1)}% 不良 ${r.paper.不良個数}` +
      ` | アプリ 売上 ${(r.app.売上 / 1e8).toFixed(1)}億 遵守 ${((r.app.納期遵守率 ?? 0) * 100).toFixed(1)}% 不良 ${r.app.不良個数}  (${r.ms}ms)`,
  );
}

const keys = ['売上', '出荷', '納期遵守率', '不良率', '不良個数', '不良金額', '受注', '断り', '平均リードタイム日', '設備稼働率', '探した回数', 'クレーム', '遅れで取消', '休日出勤', '納期延長', '遅延率で停止', '取りこぼし', '残業月平均時間'];
const stat = (arr) => {
  const m = arr.reduce((a, b) => a + b, 0) / arr.length;
  const sd = Math.sqrt(arr.reduce((a, b) => a + (b - m) ** 2, 0) / arr.length);
  return { 平均: m, 標準偏差: sd };
};
const summary = {};
for (const k of keys) {
  summary[k] = {
    paper: stat(rows.map((r) => r.paper[k] ?? 0)),
    app: stat(rows.map((r) => r.app[k] ?? 0)),
  };
}
console.log('\n--- 平均 ± 標準偏差(紙 / アプリ) ---');
for (const k of keys) {
  const f = (x) => (Math.abs(x) >= 1000 ? x.toExponential(3) : x.toFixed(4));
  console.log(`${k.padEnd(12)} 紙 ${f(summary[k].paper.平均)} ±${f(summary[k].paper.標準偏差)} | アプリ ${f(summary[k].app.平均)} ±${f(summary[k].app.標準偏差)}`);
}
if (outName) {
  const dir = path.join(here, 'out');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, `${outName}.json`), JSON.stringify({ input, rows, summary }, null, 2));
  const csv = ['指標,紙の平均,紙の標準偏差,アプリの平均,アプリの標準偏差'];
  for (const k of keys) csv.push([k, summary[k].paper.平均, summary[k].paper.標準偏差, summary[k].app.平均, summary[k].app.標準偏差].join(','));
  fs.writeFileSync(path.join(dir, `${outName}.csv`), '﻿' + csv.join('\n'));
  console.log(`保存: out/${outName}.json, out/${outName}.csv`);
}
