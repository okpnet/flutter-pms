import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import jsyaml from '../vendor/js-yaml.mjs';
import { Rng, rngFor } from '../src/engine/rng.js';
import { Calendar } from '../src/engine/calendar.js';
import { makeConfig } from '../src/engine/config.js';
import { createPair } from '../src/engine/index.js';
import { buildBundle } from '../build.js';

const input = jsyaml.load(fs.readFileSync(new URL('../inputset.yaml', import.meta.url), 'utf8'));
const short = (seed = 1) => ({ ...input, seed, period: { ...input.period, years: 0.3 } });

function run(sim) {
  while (!sim.finished) sim.step();
  return sim.summary();
}

// 乱数は、同じ種なら同じ列になる
test('rng: same seed gives same sequence', () => {
  const a = new Rng(42);
  const b = new Rng(42);
  for (let i = 0; i < 100; i++) assert.equal(a.next(), b.next());
  assert.notEqual(rngFor(1, 'x', 1).next(), rngFor(1, 'x', 2).next());
});

// 暦: 3 年の稼働日は約 750 日で、直と営業時間が決まる
test('calendar: workdays, shifts and office hours', () => {
  const cfg = makeConfig(input);
  const cal = new Calendar(cfg, 1200);
  const wd = cal.cum[3 * 365 + 1];
  assert.ok(wd > 735 && wd < 765, `稼働日 ${wd}`);
  // 2027-01-04(月)
  assert.equal(cal.prodShift(7 * 60), 0); // 7:00 は 1 直
  assert.equal(cal.prodShift(10.5 * 60), -1); // 休憩
  assert.equal(cal.prodShift(16 * 60), 1); // 2 直
  assert.equal(cal.prodShift(3 * 60), -1); // 夜間
  assert.equal(cal.prodShift(6 * 1440 + 8 * 60), -1); // 日曜
  // 稼働日は、どの月も 21 日
  const perMonth = new Map();
  for (let d = 0; d < 36 * 28; d++) if (cal.isWorkday(d)) perMonth.set(cal.monthKey[d], (perMonth.get(cal.monthKey[d]) || 0) + 1);
  assert.ok([...perMonth.values()].slice(0, 30).every((x) => x === 21));
  assert.equal(cal.officeOn(9 * 60), true);
  assert.equal(cal.officeOn(12.5 * 60), false);
  const t = cal.addWorkdays(0, 5); // 5 稼働日後(月曜の次の月曜)の始業
  assert.equal(t, 5 * 1440 + 510); // 1 月は平日が 20 日のため、最初の土曜(9 日)が稼働日
  assert.ok(cal.isWorkday(cal.day(t)));
});

// 同じ条件・同じ種なら、同じ結果になる
test('sim: deterministic for the same seed', () => {
  const a = createPair(short(7));
  const b = createPair(short(7));
  const ra = run(a.app);
  const rb = run(b.app);
  assert.equal(ra.rev, rb.rev);
  assert.equal(ra.ship, rb.ship);
});

// 上下は、同じ世界(注文の列)から始める
test('pair: both factories share one world', () => {
  const p = createPair(short(3));
  assert.equal(p.paper.w, p.app.w);
  assert.ok(p.world.candidates.length > 50);
});

// 出荷は受注を超えず、数字がつじつまが合う
test('sim: numbers are consistent', () => {
  // 助走を 0 にして、受注と出荷を同じ期間で数える
  const p = createPair({ ...short(5), period: { ...input.period, years: 0.3, warmupDays: 0 } });
  for (const k of ['paper', 'app']) {
    const s = run(p[k]);
    assert.ok(s.accepted > 0);
    assert.ok(s.ship <= s.accepted + 1, `${k}: shipped ${s.ship} > accepted ${s.accepted}`);
    assert.ok(s.on <= s.ship);
    assert.ok(s.rev > 0);
    assert.ok(s.defRate >= 0 && s.defRate < 0.01);
  }
});

// 紙は探す時間・MRP の誤りが出て、アプリは出ない
test('variants: paper searches and errs, app scans', () => {
  const p = createPair(short(11));
  const sp = run(p.paper);
  const sa = run(p.app);
  assert.ok(sp.M.searches > 0 && sa.M.searches === 0);
  assert.ok(sp.M.mrpErrors > 0 && sa.M.mrpErrors === 0);
  assert.ok((sa.M.pt.scan || 0) > 0 && !sp.M.pt.scan);
});

// 不良の倍率を上げると不良が増える
test('quality: defect scale raises defects', () => {
  const lo = createPair({ ...short(2), quality: { scale: 1 } });
  const hi = createPair({ ...short(2), quality: { scale: 100 } });
  assert.ok(run(hi.app).def > run(lo.app).def);
});

// ブラウザ用のまとめ(simulator.bundle.js)が、src と inputset.yaml に対して最新であること。古いときは node build.js
test('bundle: simulator.bundle.js is up to date', () => {
  const file = fs.readFileSync(new URL('../simulator.bundle.js', import.meta.url), 'utf8').replace(/\r\n/g, '\n');
  assert.equal(file, buildBundle());
});
