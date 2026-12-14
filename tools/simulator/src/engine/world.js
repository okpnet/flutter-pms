// 世界(品目・注文の列・暦・平面図)。種が同じなら、上下の 2 つの工場で同じものを使う。

import { rngFor, clamp } from './rng.js';
import { deepMerge } from './config.js';
import { Sim } from './factory.js';
import { Calendar } from './calendar.js';
import { buildLayout } from './layout.js';

const LOT_OVERHEAD_MIN = 30; // ロットごとの段取り・探す・記録などの手間(分。工数の見積り用)

export function buildWorld(cfg) {
  const horizonDays = cfg.period.warmupDays + Math.ceil(cfg.period.years * 365) + 2;
  const cal = new Calendar(cfg, horizonDays);
  const layout = buildLayout(cfg);
  const types = Object.keys(cfg.equipment.machines);
  const typeWeights = types.map((t) => cfg.equipment.machines[t]);
  const o = cfg.order;
  const pr = cfg.process;

  // ---- 品目 ----
  const r = rngFor(cfg.seed, 'items');
  const items = [];
  for (let i = 0; i < cfg.market.items; i++) {
    const size = r.logUniform(o.size[0], o.size[1]);
    const u = Math.log(size / o.size[0]) / Math.log(o.size[1] / o.size[0]);
    const price = clamp(
      o.price[0] * Math.pow(o.price[1] / o.price[0], u) * r.range(0.8, 1.2),
      o.price[0],
      o.price[1],
    );
    const total = r.int(pr.procs[0], pr.procs[1]);
    const outs = [];
    if (r.chance(o.surfaceRatio)) outs.push('surface');
    if (r.chance(o.specialRatio)) outs.push('special');
    while (outs.length > total - 1) outs.pop();
    const inhouse = total - outs.length;
    // 設備の台数に比例して、種類を選ぶ(使い切ったら、また最初から)
    const route = [];
    let pool = types.map((t, k) => ({ t, w: typeWeights[k] }));
    for (let k = 0; k < inhouse; k++) {
      if (pool.length === 0) pool = types.map((t, j) => ({ t, w: typeWeights[j] }));
      const idx = r.weighted(pool.map((p) => p.w));
      const type = pool[idx].t;
      pool.splice(idx, 1);
      const pieceMin = Math.max(0.5, (price * pr.machiningRatio) / total / pr.ratePerMin);
      route.push({ kind: 'machine', type, pieceMin, setup: r.range(pr.setup[0], pr.setup[1]), auto: r.chance(cfg.equipment.autoRatio) });
    }
    for (const out of outs) route.push({ kind: 'out', out });
    items.push({
      id: i, size, price, u, route, big: size >= o.bigSize, old: !r.chance(o.newItemRatio),
      surface: outs.includes('surface'), special: outs.includes('special'),
      inspPieceMin: cfg.quality.inspBaseMin + (size / 1000) * cfg.quality.inspSizeMin,
    });
  }

  const estHours = (item, lots) => {
    let min = 0;
    for (const s of item.route) {
      if (s.kind !== 'machine') continue;
      min += lots * (o.lotSize * s.pieceMin + LOT_OVERHEAD_MIN);
    }
    return min / 60;
  };
  const lotsFor = (item, rr) =>
    clamp(Math.round(o.lots[0] + (o.lots[1] - o.lots[0]) * Math.pow(1 - item.u, 1.5) * rr.range(0.3, 1.2)), o.lots[0], o.lots[1]);

  // ---- 購入先の標準の納期(営業日) ----
  const supplierLead = [];
  for (let s = 0; s < cfg.market.suppliers; s++) supplierLead.push(r.int(4, 12));

  // ---- 注文の候補を作る(営業が受けるかどうかを決める前の、顧客からの注文の列) ----
  const cw = [];
  for (let c = 0; c < cfg.market.customers; c++) {
    cw.push(c < cfg.market.topCustomers ? cfg.market.topShare / cfg.market.topCustomers : (1 - cfg.market.topShare) / (cfg.market.customers - cfg.market.topCustomers));
  }
  const genCandidates = (lambda, tag, lastDay) => {
    const rs = rngFor(cfg.seed, tag);
    const list = [];
    let id = 0;
    for (let d = 0; d < lastDay; d++) {
      if (!cal.isWorkday(d)) continue;
      const n = rs.poisson(lambda);
      const times = [];
      for (let k = 0; k < n; k++) {
        // 営業時間(8:30〜12:00、13:00〜17:30)のどこか
        const m = rs.next() < 3.5 / 8.5 ? rs.range(510, 720) : rs.range(780, 1050);
        times.push(Math.floor(d * 1440 + m));
      }
      times.sort((a, b) => a - b);
      for (const t of times) {
        const item = items[rs.int(0, items.length - 1)];
        list.push({
          id: id++, t, customer: rs.weighted(cw), item: item.id,
          lots: lotsFor(item, rs),
          rush: rs.chance(o.rush), supplied: rs.chance(o.suppliedRatio),
          shorten: rs.chance(o.shorten), shortenAt: rs.range(0.2, 0.7), shortenCut: rs.range(o.shortenCut[0], o.shortenCut[1]),
          cancel: rs.chance(o.cancel), cancelAt: rs.range(0.1, 0.9),
        });
      }
    }
    return list;
  };

  // ---- 平均の工数・売上 ----
  const rc = rngFor(cfg.seed, 'calibrate');
  let sumH = 0;
  let sumRev = 0;
  const NS = 3000;
  for (let k = 0; k < NS; k++) {
    const it = items[rc.int(0, items.length - 1)];
    const lots = lotsFor(it, rc);
    sumH += estHours(it, lots);
    sumRev += lots * o.lotSize * it.price;
  }
  const meanHours = sumH / NS;
  const meanRevenue = sumRev / NS;

  // ---- キャパ(1 稼働日に、この工場がこなせる工数) ----
  // 既定は「測る」: 受注を制限せずに注文を詰め込み、pms_app ありの工場が実際にこなした工数を測る(紙も同じキャパとして営業が見る)。
  let capHoursPerDay;
  if (cfg.sales.capacityHours === 'measure' || cfg.sales.capacityHours === undefined) {
    const calCfg = deepMerge(cfg, {
      period: { years: 0.45, warmupDays: 0 },
      sales: { capacityHours: 1e9 },
      // キャパの測定には、方針・罰・不良の条件を入れない(条件を変えても、注文の量は同じにする)
      policy: { dueExtendMaxDays: 0, saturdayOnLate: false, dropLateRate: 0, overtimeMonthlyCapHours: 0 },
      penalty: { lateCancel: { prob: 0 }, dropOvertimeHours: 0, dropMonthlyOvertimeHours: 0 },
      overtime: { defectPerDay: 0 },
      quality: { baseDefect: 0.0005 },
    });
    const calDays = Math.ceil(0.45 * 365);
    const naive = 1000; // 詰め込みの量(1 日の注文の数。多めに)
    const totalMachines = Object.values(cfg.equipment.machines).reduce((a, b) => a + b, 0);
    const satLambda = Math.min(naive, (4 * totalMachines * 16) / meanHours);
    const calWorld = {
      cfg: calCfg, cal, layout, items, supplierLead, types, estHours, horizonDays, capHoursPerDay: 1e9, targetMonthly: 0,
      candidates: genCandidates(satLambda, 'calibration-orders', calDays),
    };
    const sim = new Sim(calCfg, calWorld, 'app');
    sim.acceptAll = true;
    const from = 60 * 1440;
    let doneFrom = 0;
    let wdFrom = 0;
    while (!sim.finished && sim.t < calDays * 1440) {
      sim.step();
      if (sim.t === from) {
        doneFrom = sim.doneHours;
        wdFrom = cal.cum[Math.floor(sim.t / 1440) + 1];
      }
    }
    const wd = cal.cum[Math.floor(sim.t / 1440) + 1] - wdFrom;
    capHoursPerDay = (sim.doneHours - doneFrom) / Math.max(1, wd);
  } else {
    capHoursPerDay = Number(cfg.sales.capacityHours);
  }
  capHoursPerDay *= cfg.sales.capacityUtil;
  const lambda = (o.arrivalLoad * capHoursPerDay) / meanHours; // 稼働日あたりの注文の件数
  const revPerHour = meanRevenue / meanHours;
  const targetMonthly = cfg.sales.targetAnnual / 12; // 売上(受注)の目標。1 年の目標を月に割る
  const candidates = genCandidates(lambda, 'orders', horizonDays - (o.drainDays ?? 60)); // 最後の drainDays 日は、注文を出さない(出荷まで見届ける。0 = 終了まで注文が来て、期間内に出荷した分だけが売上)

  return {
    cfg, cal, layout, items, candidates, supplierLead, types, estHours,
    horizonDays, lambda, meanHours, meanRevenue, capHoursPerDay, targetMonthly, revPerHour,
  };
}
