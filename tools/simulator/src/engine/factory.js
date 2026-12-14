// 工場 1 つ分のシミュレーション(紙・エクセル、または pms_app)。
// 2 分ごとに進める。上下の画面は、同じ世界(品目・注文の列)から、この工場を 2 つ作って並べる。
// 描画は知らない(描画は src/view2d)。

import { rngFor, clamp } from './rng.js';
import { center, manhattan } from './layout.js';

class Heap {
  constructor() {
    this.a = [];
    this.seq = 0;
  }
  get size() {
    return this.a.length;
  }
  peekT() {
    return this.a.length ? this.a[0][0] : Infinity;
  }
  push(t, fn) {
    const a = this.a;
    const e = [t, this.seq++, fn];
    let i = a.length;
    a.push(e);
    while (i > 0) {
      const p = (i - 1) >> 1;
      if (a[p][0] < e[0] || (a[p][0] === e[0] && a[p][1] < e[1])) break;
      a[i] = a[p];
      i = p;
    }
    a[i] = e;
  }
  pop() {
    const a = this.a;
    const top = a[0];
    const last = a.pop();
    if (a.length) {
      let i = 0;
      const n = a.length;
      for (;;) {
        let c = 2 * i + 1;
        if (c >= n) break;
        if (c + 1 < n && (a[c + 1][0] < a[c][0] || (a[c + 1][0] === a[c][0] && a[c + 1][1] < a[c][1]))) c++;
        if (last[0] < a[c][0] || (last[0] === a[c][0] && last[1] < a[c][1])) break;
        a[i] = a[c];
        i = c;
      }
      a[i] = last;
    }
    return top;
  }
}

/** 机の仕事(営業・生産管理・出荷・検査)。担当者の人数だけ同時に進み、営業時間だけ進む。 */
class Desk {
  constructor(sim, name, n) {
    this.sim = sim;
    this.name = name;
    this.srv = Array.from({ length: n }, () => ({ task: null, rem: 0 }));
    this.q = [];
  }
  add(dur, prio, cat, cb) {
    this.q.push({ dur: Math.max(2, dur), prio, cat, cb });
  }
  step() {
    const sim = this.sim;
    if (!sim.officeOn) return;
    for (const s of this.srv) {
      if (!s.task) continue;
      s.rem -= sim.dt;
      sim.pt(s.task.cat, sim.dt);
      if (s.rem <= 0) {
        const tk = s.task;
        s.task = null;
        tk.cb();
      }
    }
    if (this.q.length === 0) return;
    for (const s of this.srv) {
      if (s.task || this.q.length === 0) continue;
      let bi = 0;
      for (let i = 1; i < this.q.length; i++) if (this.q[i].prio < this.q[bi].prio) bi = i;
      s.task = this.q.splice(bi, 1)[0];
      s.rem = s.task.dur;
    }
  }
  get busy() {
    let n = 0;
    for (const s of this.srv) if (s.task) n++;
    return n;
  }
}

function newMetrics() {
  return {
    accepted: 0, acceptedOver: 0, rejected: 0, lostCustomers: 0,
    shipped: 0, onTime: 0, lateDays: 0, revenue: 0, leadSum: 0,
    shortenReq: 0, shortenOk: 0, canceled: 0, cancelLoss: 0,
    produced: 0, internalDef: 0, escapedDef: 0, defCost: 0, claims: 0, remakes: 0, rechecks: 0, reworkDone: 0,
    mrpRuns: 0, mrpErrors: 0, entryErrors: 0, reMrp: 0,
    searches: 0, lostLots: 0, instrLost: 0, misreads: 0, overflow: 0, outsourced: 0,
    failures: 0, downMin: 0, inquiries: 0, maints: 0, otDays: 0, otDaysRate: 0, otDaysLate: 0, otDaysDefect: 0, dropped: 0, lateCanceled: 0, defOtSkipped: 0, defReMrp: 0, satWork: 0, extended: 0, dropLate: 0, otMin: 0,
    pt: {},
  };
}

export class Sim {
  constructor(cfg, world, name) {
    this.cfg = cfg;
    this.w = world;
    this.cal = world.cal;
    this.layout = world.layout;
    this.name = name;
    this.V = cfg.variants[name];
    this.rng = rngFor(cfg.seed, 'sim', name);
    this.dt = cfg.dt;
    this.t = 0;
    this.heap = new Heap();
    this.nextCand = 0;
    this.horizon = (cfg.period.warmupDays + Math.ceil(cfg.period.years * 365)) * 1440;
    this.warmupDays = cfg.period.warmupDays;
    this.finished = false;
    this.acceptAll = false; // 測定用: 営業が受注を制限しない
    this.doneHours = 0; // こなした工数の累計(キャパの測定用)

    this.active = []; // 受入済み・未出荷の注文
    this.lotSeq = 0;
    this.internalSeq = 1000000;
    this.pendingRelease = [];
    this.transportQ = [];
    this.penalties = [];
    this.loadSnap = new Map();
    this.itemSeen = new Set(world.items.filter((i) => i.old).map((i) => i.id));

    this.queues = {};
    this.qWork = {};
    this.typeCount = {};
    for (const t of world.types) {
      this.queues[t] = [];
      this.qWork[t] = 0;
      this.typeCount[t] = cfg.equipment.machines[t];
    }
    this.machines = world.layout.machines.map((m) => ({
      id: m.id, type: m.type, x: m.x, y: m.y, state: 'idle', rem: 0, lot: null, worker: null,
      lastItem: -1, pendingMaint: false, repair: 0, minor: false, auto: false, runAcc: 0, busyAcc: 0, downAcc: 0, maintAcc: 0,
      rng: rngFor(cfg.seed, 'machine', m.id),
    }));
    this.workers = [];
    const per = cfg.people.production / 2;
    const newPer = Math.round(per * cfg.people.newcomerRatio);
    for (let s = 0; s < 2; s++) {
      for (let i = 0; i < per; i++) {
        this.workers.push({ id: s * per + i, shift: s, newcomer: i < newPer, state: 'idle', rem: 0, machine: null, task: null });
      }
    }
    this.forklifts = Array.from({ length: cfg.equipment.forklifts }, () => ({ state: 'idle', rem: 0, total: 0, task: null, worker: null }));
    this.desk = {
      sales: new Desk(this, 'sales', cfg.people.sales),
      planning: new Desk(this, 'planning', cfg.people.planning),
      ship: new Desk(this, 'ship', cfg.people.shipping),
      insp: new Desk(this, 'insp', cfg.people.inspection),
    };
    this.inspMachines = world.layout.inspection.map((m) => ({ id: m.id, x: m.x, y: m.y, busy: false }));

    const n = world.horizonDays + 5;
    this.dayRev = new Float64Array(n);
    this.dayShip = new Int32Array(n);
    this.dayOn = new Int32Array(n);
    this.dayDef = new Int32Array(n);
    this.dayDefCost = new Float64Array(n);
    this.dayProd = new Int32Array(n);
    this.otStreak = 0;
    this.extraWork = new Uint8Array(n); // 休日出勤の日(土曜)
    this.otPlanMonth = 0; // その月に決めた残業の分(上限の判定)
    this.otMonthMin = 0; // その月の残業の分(月が変わると 0 に戻る)
    this.otDayMin = new Float32Array(n); // 日ごとの残業の分(直近 30 日の合計で、注文の取りこぼしを決める)
    this.lastWorkday = -1;
    this.dayOT = new Uint8Array(n); // その日の夜(翌日の 0 時から)に、残業をする日
    this.overtimeNow = false;
    this.dayBase = 0;
    this.M = newMetrics();
    this.curDay = -1;
    this.monthKey = -1;
    this.intakeMonth = 0;
    this.delayDays = 0;
    this.lateCount = 0;
    this.lateRate = 0;
    this.shift = -1;
    this.officeOn = false;
    this.attended = 0;
    this.rngWalk = 72; // m/分(1.2 m/秒)
  }

  // ---- 道具 ----
  at(time, fn) {
    this.heap.push(Math.max(time, this.t + 1), fn);
  }
  pt(cat, min) {
    this.M.pt[cat] = (this.M.pt[cat] || 0) + min;
  }
  /** 新人の倍率(人の動作)。 */
  fac(newcomer) {
    const p = this.cfg.people;
    const isNew = newcomer === undefined ? this.rng.chance(p.newcomerRatio) : newcomer;
    return isNew ? this.rng.range(p.newcomerFactor[0], p.newcomerFactor[1]) : 1;
  }
  between(a) {
    return Array.isArray(a) ? this.rng.range(a[0], a[1]) : a;
  }
  zone(lot) {
    return center(this.layout, lot.loc);
  }
  prio(order) {
    return this.V.batchRelease ? order.id : order.dueSched;
  }
  get day() {
    return Math.floor(this.t / 1440);
  }

  // ---- 1 ステップ ----
  step() {
    if (this.finished) return;
    const prev = this.t;
    const t = (this.t += this.dt);
    const cal = this.cal;
    const day = Math.floor(t / 1440);
    if (day !== this.curDay) this.newDay(day);
    this.shift = cal.prodShift(t, this.extraWork);
    this.overtimeNow = false;
    if (this.shift < 0 && day > 0 && this.dayOT[day - 1] && t - day * 1440 < this.cfg.overtime.minutes) {
      this.shift = 1; // 2 直の残業(前の日の夜の続き)
      this.overtimeNow = true;
      this.M.otMin += this.dt;
      this.otDayMin[day] += this.dt;
      this.otMonthMin += this.dt;
    }
    this.officeOn = cal.officeOn(t);

    while (this.heap.peekT() <= t) this.heap.pop()[2]();
    const cand = this.w.candidates;
    while (this.nextCand < cand.length && cand[this.nextCand].t <= t) this.onArrival(cand[this.nextCand++]);

    if (cal.isWorkday(day)) {
      const m0 = prev - day * 1440;
      const m1 = t - day * 1440;
      if (m0 < 510 && m1 >= 510) this.morning();
      if (m0 < 1050 && m1 >= 1050) this.evening();
    }

    this.stepPeople();
    this.stepMachines();
    this.dispatch();
    for (const d of Object.values(this.desk)) d.step();
    this.updateInspMachines();
    if (t >= this.horizon) this.finished = true;
  }

  newDay(day) {
    this.curDay = day;
    const cal = this.cal;
    if (day === this.warmupDays) this.resetMetrics(day);
    const mk = cal.monthKey[day];
    if (mk !== this.monthKey) {
      this.monthKey = mk;
      this.intakeMonth = 0;
      this.otMonthMin = 0;
      this.otPlanMonth = 0;
    }
    if (cal.isWorkday(day)) {
      // 残業の夜が続いた稼働日の数(残業のない稼働日で 0 に戻る)。疲れによる不良の増加に使う
      if (this.lastWorkday >= 0) this.otStreak = this.dayOT[this.lastWorkday] ? this.otStreak + 1 : 0;
      this.lastWorkday = day;
      const wd = cal.wdOfMonth[day];
      for (const m of this.machines) if ((m.id % 20) + 1 === wd) m.pendingMaint = true;
    }
  }

  resetMetrics(day) {
    this.M = newMetrics();
    this.dayBase = day;
    for (const m of this.machines) m.runAcc = 0;
  }

  morning() {
    const V = this.V;
    if (V.batchRelease) {
      const lots = this.pendingRelease;
      this.pendingRelease = [];
      this.desk.planning.add(20 + 0.5 * lots.length, this.t, 'release', () => {
        for (const o of this.active) {
          if (o.pendingDue != null) {
            o.dueSched = o.pendingDue;
            o.pendingDue = null;
          }
        }
        for (const lot of lots) if (!lot.order.canceled) this.startLot(lot);
      });
    }
    // 進捗の問い合わせ(電話・聞きに行く)
    for (const o of this.active) {
      if (o.internal) continue;
      if (this.rng.chance(V.inquiryProb)) {
        this.M.inquiries++;
        this.desk.planning.add(this.between(V.inquiryMin) * this.fac(), this.t, 'inquiry', () => {});
      }
    }
  }

  evening() {
    if (this.V.loadSnapshot) {
      this.loadSnap = new Map();
      for (const o of this.active) this.loadSnap.set(o.id, o.remHours);
    }
    const lc = this.cfg.penalty.lateCancel;
    if (lc.prob > 0) {
      // 納期遅延の罰: 納期を graceDays 日過ぎても出荷できない注文を、顧客が取り消す(1 注文につき 1 回だけ決める)
      const cut = this.active.filter((o) => !o.internal && !o.lateChecked && this.t > o.dueT + lc.graceDays * 1440);
      for (const o of cut) {
        o.lateChecked = true;
        if (rngFor(this.cfg.seed, 'lateCancel', o.id).chance(lc.prob)) {
          this.M.lateCanceled++;
          this.cancelOrder(o);
        }
      }
    }
    let late = 0;
    let ext = 0;
    for (const o of this.active) {
      if (o.internal) continue;
      ext++;
      if (this.t > o.dueT) late++;
    }
    this.lateCount = late;
    this.lateRate = ext > 0 ? late / ext : 0; // 納期遅延率(延ばした納期で数える)
    const pol = this.cfg.policy;
    if (late > 0 && pol.dueExtendMaxDays > 0) {
      // 納期遅れが出ているあいだ、遅れていない他の注文の納期を、1 日ずつ、最大 dueExtendMaxDays 日まで延ばす
      for (const o of this.active) {
        if (o.internal || this.t > o.dueT || (o.extDays || 0) >= pol.dueExtendMaxDays) continue;
        o.dueT += 1440;
        o.extDays = (o.extDays || 0) + 1;
        this.M.extended++;
      }
    }
    if (late > 0 && pol.saturdayOnLate && this.day % 7 === 4 && !this.cal.workday[this.day + 1]) {
      this.extraWork[this.day + 1] = 1; // 金曜の夕方に納期遅れがあれば、土曜に出勤する(開始日は月曜)
      this.M.satWork++;
    }
    const q = this.cfg.quality;
    if (late > 0) this.delayDays++;
    else this.delayDays = 0;
    // 不良の確率が初期値の 3 倍を超えたら、今夜、2 時間の残業をして、遅れの解消をもくろむ
    if (this.cfg.overtime.defectMultiple > 0 && this.pDefect() > this.cfg.overtime.defectMultiple * q.baseDefect * q.scale) this.requestOvertime(1);
    // 納期遅延が発生している(納期を過ぎた受注がある)ときも、今夜、残業して遅れを取り戻す
    if (late > 0 && this.lateRate > this.cfg.policy.overtimeLateRate) this.requestOvertime(2);
  }

  /** 今夜(その日の 24:00 から)の残業を決める。bit 1 = 不良の確率が高い、bit 2 = 納期遅延が発生している、bit 4 = 不良が発生した(作り直し・クレーム)。 */
  requestOvertime(bit) {
    const d = this.day;
    const had = this.dayOT[d];
    if (had & bit) return;
    const capH = this.cfg.policy.overtimeMonthlyCapHours;
    if (!had && capH > 0) {
      if ((this.otPlanMonth + this.cfg.overtime.minutes) / 60 > capH) return; // 月の上限に達したら、残業しない
      this.otPlanMonth += this.cfg.overtime.minutes;
    }
    this.dayOT[d] = had | bit;
    if (!had) this.M.otDays++;
    if (bit === 1) this.M.otDaysRate++;
    else if (bit === 2) this.M.otDaysLate++;
    else this.M.otDaysDefect++;
  }

  /** 不良で残業するか。既定は、いつも残業する。defectOvertimeSlackDays > 0 のときは、作り直す注文の納期までの余裕が、その営業日より少ないときだけ。 */
  defectOvertime(o) {
    const slack = this.cfg.policy.defectOvertimeSlackDays;
    if (slack > 0 && o.dueT > this.t && this.cal.workdaysBetween(this.cal.day(this.t), this.cal.day(o.dueT)) >= slack) {
      this.M.defOtSkipped++;
      return;
    }
    this.requestOvertime(4);
  }

  pDefect() {
    const q = this.cfg.quality;
    const ov = this.cfg.overtime;
    const tired = ov.defectPerDay > 0 ? Math.min(ov.defectCap, ov.defectPerDay * this.otStreak) : 0; // 残業が続くほど不良が増える(倍率 scale は掛けない)
    return (q.baseDefect + Math.min(q.cap, q.perDelayDay * this.delayDays)) * q.scale + tired;
  }

  // ---- 注文 ----
  penaltyOf(customer) {
    let p = 0;
    for (const x of this.penalties) if (x.customer === customer && x.until > this.t) p += x.p;
    return Math.min(0.3, p);
  }

  stdLeadDays(item, rush) {
    const o = this.cfg.order;
    let n = o.stdLeadDays + (item.surface ? o.surfaceExtra : 0) + (item.special ? o.specialExtra : 0);
    if (rush) n = Math.max(5, Math.ceil(n / o.rushDivisor));
    return n;
  }

  makeOrder(c, internal) {
    const item = this.w.items[c.item];
    const o = {
      id: c.id, cand: c, item, customer: c.customer, lotsN: c.lots, internal: !!internal,
      supplied: c.supplied, rush: c.rush, pieces: c.lots * this.cfg.order.lotSize,
      revenue: internal ? 0 : c.lots * this.cfg.order.lotSize * item.price,
      estHours: this.w.estHours(item, c.lots), lots: [], canceled: false, shipped: false,
      rng: rngFor(this.cfg.seed, 'order', c.id), accT: 0, dueT: 0, dueSched: 0, pendingDue: null,
      entryErr: false, lead: null,
    };
    o.remHours = o.estHours;
    const dueRng = rngFor(this.cfg.seed, 'entry', c.id);
    o.entryErr = dueRng.chance(this.V.entryError);
    return o;
  }

  addLots(o, count, size) {
    for (let i = 0; i < count; i++) o.lots.push(this.makeLot(o, o.lots.length, size));
  }

  makeLot(o, idx, n) {
    return {
      id: ++this.lotSeq, order: o, idx, n, step: 0, state: 'mat', loc: 'mat', availableAt: 0,
      big: o.item.big, matAt: null, matReady: false, canceled: false, defects: 0, remake: false, started: false,
      rng: rngFor(this.cfg.seed, 'lot', o.id, idx, o.lots.length),
    };
  }

  onArrival(c) {
    const pen = this.penaltyOf(c.customer);
    if (pen > 0 && this.rng.chance(pen)) {
      this.M.lostCustomers++;
      return;
    }
    const o = this.makeOrder(c, false);
    const lead = this.stdLeadDays(o.item, c.rush);
    const dueDay = this.cal.day(this.cal.addWorkdays(c.t, lead));
    o.dueT = dueDay * 1440 + this.cal.sh.day.end;
    o.dueOrig = o.dueT; // 遵守率は、もとの納期で数える
    o.dueSched = o.dueT;
    this.desk.sales.add(this.V.orderEntryMin * this.fac(), c.t, 'entry', () => this.decide(o));
  }

  remainingOf(o) {
    if (this.V.loadSnapshot && this.loadSnap.has(o.id)) return this.loadSnap.get(o.id);
    return o.remHours;
  }

  canAccept(o, dueT, selfRemain) {
    const cal = this.cal;
    const wd = Math.max(1, cal.workdaysBetween(cal.day(this.t), cal.day(dueT)));
    const cap = this.w.capHoursPerDay * wd * this.cfg.sales.planningUtil;
    let load = 0;
    for (const x of this.active) {
      if (x === o || x.dueT > dueT) continue;
      load += this.remainingOf(x);
    }
    const noise = this.V.loadError > 0 ? this.rng.range(1 - this.V.loadError, 1 + this.V.loadError) : 1;
    return load * noise + selfRemain <= cap;
  }

  belowTarget() {
    const d = this.day;
    const frac = this.cal.wdOfMonth[d] / Math.max(1, this.cal.wdInMonth[d]);
    return this.intakeMonth < this.w.targetMonthly * frac;
  }

  decide(o) {
    const M = this.M;
    const lim = this.cfg.penalty.dropOvertimeHours;
    const limM = this.cfg.penalty.dropMonthlyOvertimeHours;
    const dl = this.cfg.policy.dropLateRate;
    if (!this.acceptAll && dl > 0 && this.lateRate > dl) {
      // 納期遅延率が dl を超えているあいだは、新しい注文を取りこぼす
      M.dropped++;
      M.dropLate++;
      M.rejected++;
      return;
    }
    if ((limM > 0 && this.otMonthMin / 60 > limM) || (lim > 0 && this.sumDays(this.otDayMin, this.day - 29, this.day) / 60 > lim)) {
      // 納期遅延の罰: 直近 30 日の残業が lim 時間を超えているあいだは、新しい注文を取りこぼす
      M.dropped++;
      M.rejected++;
      return;
    }
    let ok = this.acceptAll || this.canAccept(o, o.dueT, o.estHours);
    let over = false;
    if (!ok && this.belowTarget() && this.rng.chance(this.cfg.sales.overCapacityAccept)) {
      ok = true;
      over = true;
    }
    if (!ok) {
      M.rejected++;
      return;
    }
    M.accepted++;
    if (over) M.acceptedOver++;
    this.intakeMonth += o.revenue;
    o.accT = this.t;
    this.active.push(o);
    this.addLots(o, o.lotsN, this.cfg.order.lotSize);
    const span = Math.max(1440, o.dueT - o.accT);
    const c = o.cand;
    if (c.cancel) this.at(o.accT + c.cancelAt * span, () => this.cancelOrder(o));
    if (c.shorten) this.at(o.accT + c.shortenAt * span, () => this.onShortenRequest(o, c.shortenCut));
    // 営業が生産管理へ伝票を回す(注文金額が大きいほど時間がかかる)→ 生産管理の MRP
    const h = this.V.handoff;
    const handoff = Math.min(h.cap, h.base + (o.revenue / 1e6) * h.perMillion);
    this.desk.sales.add(handoff * this.fac(), this.t, 'handoff', () => {
      this.desk.planning.add(this.between(this.V.mrpMin) * this.fac(), this.t, 'mrp', () => this.mrpDone(o));
    });
  }

  onShortenRequest(o, cut) {
    if (o.canceled || o.shipped) return;
    const M = this.M;
    M.shortenReq++;
    this.desk.sales.add(this.V.orderEntryMin * this.fac(), this.t, 'entry', () => {
      if (o.canceled || o.shipped) return;
      const remain = o.dueT - this.t;
      if (remain < 2880) return;
      const newDay = this.cal.day(this.t + remain * (1 - cut));
      const newDue = this.cal.endOfDay(newDay);
      if (newDue <= this.t + 1440) return;
      let ok = this.canAccept(o, newDue, o.remHours);
      if (!ok && this.belowTarget() && this.rng.chance(this.cfg.sales.overCapacityAccept)) ok = true;
      if (!ok) return;
      M.shortenOk++;
      o.dueT = newDue;
      o.dueOrig = newDue;
      o.extDays = 0;
      if (this.V.batchRelease) {
        if (!this.rng.chance(this.V.changeMiss)) o.pendingDue = newDue;
      } else {
        o.dueSched = newDue;
      }
      this.reMrp(o, null);
    });
  }

  cancelOrder(o) {
    if (o.canceled || o.shipped) return;
    o.canceled = true;
    this.M.canceled++;
    const progress = clamp(1 - o.remHours / Math.max(1, o.estHours), 0, 1);
    this.M.cancelLoss += o.revenue * progress;
    for (const lot of o.lots) lot.canceled = true;
    for (const t of Object.keys(this.queues)) {
      const q = this.queues[t];
      for (let i = q.length - 1; i >= 0; i--) {
        if (q[i].order === o) {
          this.qWork[t] -= this.runMin(q[i]);
          q.splice(i, 1);
        }
      }
    }
    this.removeActive(o);
    this.reMrp(o, null);
  }

  removeActive(o) {
    const i = this.active.indexOf(o);
    if (i >= 0) this.active.splice(i, 1);
  }

  // ---- MRP・材料 ----
  leadFor(o) {
    const r = o.rng;
    const m = this.cfg.material;
    let base;
    let lateDays = 0;
    let shortDays = 0;
    if (o.supplied) {
      base = r.int(m.supplyLead[0], m.supplyLead[1]);
      if (r.chance(m.supplyLate.prob)) lateDays = r.int(m.supplyLate.days[0], m.supplyLate.days[1]);
      if (r.chance(m.supplyShort.prob)) shortDays = m.supplyShort.days;
    } else {
      const sup = r.int(0, this.cfg.market.suppliers - 1);
      base = clamp(this.w.supplierLead[sup] + r.int(-2, 2), 3, 15);
      if (r.chance(m.purchaseLate.prob)) lateDays = r.int(m.purchaseLate.days[0], m.purchaseLate.days[1]);
      if (r.chance(m.purchaseShort.prob)) shortDays = m.purchaseShort.days;
    }
    return { base, lateDays, shortDays };
  }

  mrpDone(o) {
    if (o.canceled) return;
    const M = this.M;
    const cal = this.cal;
    const r = this.rng;
    M.mrpRuns++;
    const L = (o.lead = this.leadFor(o));
    let err = null;
    if (this.V.mrpError > 0 && r.chance(this.V.mrpError)) {
      err = r.pick(['short', 'omit', 'date']);
      M.mrpErrors++;
    } else if (o.entryErr) {
      err = 'date';
      M.entryErrors++;
    }
    const n = o.lots.length;
    const plannedT = cal.addWorkdays(this.t, L.base);
    const days = L.base + L.lateDays;
    const arr = new Array(n).fill(cal.addWorkdays(this.t, days));
    if (L.shortDays > 0) {
      const k = Math.max(1, Math.ceil(n * 0.2));
      for (let i = n - k; i < n; i++) arr[i] = cal.addWorkdays(this.t, days + L.shortDays);
    }
    if (err === 'date') {
      const add = r.int(this.cfg.material.errorDays[0], this.cfg.material.errorDays[1]);
      for (let i = 0; i < n; i++) arr[i] = cal.addWorkdays(this.t, days + add);
    } else if (err === 'short') {
      const k = Math.ceil(n * r.range(0.6, 0.8));
      for (let i = k; i < n; i++) arr[i] = null;
    } else if (err === 'omit') {
      arr.fill(null);
    }
    for (let i = 0; i < n; i++) if (arr[i] != null) this.setMat(o.lots[i], arr[i]);
    this.watchMaterial(o, plannedT);
  }

  setMat(lot, time) {
    lot.matAt = time;
    this.at(time, () => {
      if (lot.matAt === time && !lot.matReady) this.matArrive(lot);
    });
  }

  matArrive(lot) {
    if (lot.canceled) return;
    lot.matReady = true;
    if (this.V.batchRelease) this.pendingRelease.push(lot);
    else this.startLot(lot);
  }

  /** 入荷が予定どおりかを確かめる。紙は、確かめるのが 0〜1 日遅れる。 */
  watchMaterial(o, plannedT) {
    const lag = this.between(this.V.detectLagDays) * 1440;
    this.at(plannedT + lag, () => {
      if (o.canceled) return;
      const need = o.lots.filter((l) => !l.matReady && (l.matAt == null || l.matAt > this.t));
      if (need.length) this.reMrp(o, need);
    });
  }

  reMrp(o, lots) {
    this.M.reMrp++;
    this.desk.planning.add(this.between(this.V.mrpMin) * this.fac(), this.t, 'mrp', () => {
      if (o.canceled || !lots) return;
      const err = this.V.mrpError > 0 && this.rng.chance(this.V.mrpError);
      const base = o.lead ? o.lead.base : 5;
      if (!err) {
        const arrive = this.cal.addWorkdays(this.t, Math.max(1, Math.ceil(base * this.cfg.material.rushFactor)));
        for (const l of lots) if (!l.matReady && (l.matAt == null || l.matAt > arrive)) this.setMat(l, arrive);
      } else {
        const nullLots = lots.filter((l) => !l.matReady && l.matAt == null);
        if (nullLots.length) {
          this.at(this.cal.addWorkdays(this.t, this.rng.int(1, 3)), () => {
            if (!o.canceled) this.reMrp(o, nullLots.filter((l) => !l.matReady && l.matAt == null));
          });
        }
      }
    });
  }

  startLot(lot) {
    if (lot.canceled) return;
    if (this.rng.chance(this.V.instructionLost)) {
      this.M.instrLost++;
      this.at(this.cal.addWorkdays(this.t, 2), () => this.advance(lot));
      return;
    }
    this.advance(lot);
  }

  // ---- ロットの流れ ----
  runMin(lot) {
    const st = lot.order.item.route[lot.step];
    return st && st.kind === 'machine' ? st.pieceMin * lot.n : 0;
  }

  advance(lot) {
    if (lot.canceled) return;
    const route = lot.order.item.route;
    if (lot.step >= route.length) return this.toInspection(lot);
    const st = route[lot.step];
    const oc = this.cfg.process.outsource;
    if (st.kind === 'out') {
      this.sendOut(lot, this.rng.int(oc[st.out][0], oc[st.out][1]), false);
      return;
    }
    // あふれたときは、同じ製造を委託する
    const wait = this.qWork[st.type] / (this.typeCount[st.type] * 960 * 0.85);
    if (wait > oc.overflowWaitDays) {
      this.M.overflow++;
      this.sendOut(lot, this.rng.int(oc.overflow[0], oc.overflow[1]), true);
      return;
    }
    this.moveLot(lot, st.type, () => this.enqueue(lot));
  }

  sendOut(lot, days, overflow) {
    this.M.outsourced++;
    lot.state = 'out';
    lot.loc = 'outq';
    this.at(this.cal.addWorkdays(this.t, days), () => {
      if (lot.canceled) return;
      lot.step++;
      lot.loc = 'outq';
      this.advance(lot);
    });
    void overflow;
  }

  enqueue(lot) {
    if (lot.canceled) return;
    const st = lot.order.item.route[lot.step];
    lot.state = 'queue';
    this.queues[st.type].push(lot);
    this.qWork[st.type] += st.pieceMin * lot.n;
  }

  /** 大きいロットはフォークリフトで運ぶ。小さいロットは、作業者が持って歩く(次の作業の時間に含める)。 */
  moveLot(lot, to, cb) {
    if (lot.big && lot.loc !== to) {
      lot.state = 'transport';
      this.transportQ.push({ lot, from: lot.loc, to, cb });
    } else {
      cb();
    }
  }

  toInspection(lot) {
    this.moveLot(lot, 'inspq', () => {
      if (lot.canceled) return;
      const walk = lot.big ? 0 : manhattan(center(this.layout, lot.loc), center(this.layout, 'inspq')) / this.rngWalk;
      lot.loc = 'inspq';
      lot.state = 'inspq';
      const q = this.cfg.quality;
      const p = this.pDefect();
      let d = 0;
      for (let i = 0; i < lot.n; i++) if (lot.rng.next() < p) d++;
      lot.defects = d;
      this.M.produced += lot.n;
      this.dayProd[this.day] += lot.n;
      const V = this.V;
      const dur = (q.sample * lot.order.item.inspPieceMin + walk + 2 + V.recordMin) * this.fac();
      this.desk.insp.add(dur, this.prio(lot.order), 'inspect', () => this.inspected(lot));
    });
  }

  inspected(lot) {
    if (lot.canceled) return;
    const q = this.cfg.quality;
    const d = lot.defects;
    let found = false;
    for (let i = 0; i < d; i++) if (lot.rng.next() < q.sample / this.cfg.order.lotSize) found = true;
    if (found) {
      lot.state = 'sort';
      const dur = lot.n * q.sortMinPerPiece * this.fac();
      this.desk.insp.add(dur, -1, 'inspect', () => {
        if (lot.canceled) return;
        this.scrap(lot, lot.defects);
        this.traceOut(lot.order);
        this.passed(lot);
      });
    } else {
      this.passed(lot);
    }
  }

  scrap(lot, d) {
    if (d <= 0) return;
    const M = this.M;
    const o = lot.order;
    M.internalDef += d;
    M.defCost += d * o.item.price;
    this.dayDef[this.day] += d;
    this.dayDefCost[this.day] += d * o.item.price;
    this.defectOvertime(o); // 不良の作り直しのため、今夜、残業する(納期が間に合うなら、残業しない設定もある)
    lot.n -= d;
    lot.defects = 0;
    // 作り直し(特急)
    const re = this.makeLot(o, o.lots.length, d);
    re.remake = true;
    o.lots.push(re);
    M.remakes++;
    this.remakeMaterial(re, o);
  }

  /** 作り直しの材料の手配。既定は一律の日数。mrpOnDefect のときは、再 MRP(生産管理の机で計算。紙は間違えることがある)で手配する。 */
  remakeMaterial(re, o) {
    if (!this.cfg.policy.mrpOnDefect) {
      const at = this.cal.addWorkdays(this.t, this.cfg.shipping.rework.materialDays);
      re.matAt = at;
      this.at(at, () => this.matArrive(re));
      return;
    }
    this.M.reMrp++;
    this.M.defReMrp++;
    this.desk.planning.add(this.between(this.V.mrpMin) * this.fac(), this.t, 'mrp', () => {
      if (re.canceled || o.canceled) return;
      const err = this.V.mrpError > 0 && this.rng.chance(this.V.mrpError);
      const ea = this.cfg.material.errorDays;
      if (err) this.M.mrpErrors++;
      const days = err ? this.rng.int(ea[0], ea[1]) : 1;
      this.setMat(re, this.cal.addWorkdays(this.t, days));
    });
  }

  /** 不良の影響範囲を調べる(紙は伝票をたどる)。疑わしいロットを再検査する。 */
  traceOut(order) {
    const V = this.V;
    const k = V.suspectLots;
    const dur = this.between(V.traceMin) * k * this.fac();
    this.desk.planning.add(dur, this.t, 'trace', () => {
      const pool = [];
      for (const o of this.active) {
        if (o === order || o.canceled) continue;
        for (const l of o.lots) if (l.state === 'inspq' || l.state === 'pack') pool.push(l);
      }
      for (let i = 0; i < k && pool.length; i++) {
        const lot = pool.splice(this.rng.int(0, pool.length - 1), 1)[0];
        this.M.rechecks++;
        this.desk.insp.add(lot.n * this.cfg.quality.sortMinPerPiece * 0.5 * this.fac(), -1, 'inspect', () => {
          if (lot.canceled || lot.order.shipped) return;
          if (lot.defects > 0) this.scrap(lot, lot.defects);
        });
      }
    });
  }

  passed(lot) {
    lot.state = 'pack';
    lot.loc = 'fg';
    this.readyCheck(lot.order);
  }

  readyCheck(o) {
    if (o.canceled || o.shipped) return;
    for (const l of o.lots) if (l.state !== 'pack') return;
    if (o.internal) {
      o.shipped = true;
      this.M.reworkDone++;
      this.removeActive(o);
      return;
    }
    if (o.shipRequested) return;
    o.shipRequested = true;
    const go = () => {
      const dur = Math.max(2, o.lots.length * this.cfg.shipping.packMinPerLot) * this.fac();
      this.desk.ship.add(dur, this.t, 'pack', () => {
        const trip = this.cal.nextTrip(this.t, this.cfg.shipping.trips);
        this.at(trip, () => this.shipOrder(o));
      });
    };
    if (this.V.transcribeShip) {
      const start = this.cal.nextOfficeStart(this.t + 1);
      this.at(start + 30 + Math.floor(this.rng.range(0, 120)), go);
    } else {
      go();
    }
  }

  shipOrder(o) {
    if (o.canceled || o.shipped) return;
    o.shipped = true;
    o.shipT = this.t;
    const M = this.M;
    const day = this.day;
    let pieces = 0;
    let bad = 0;
    for (const l of o.lots) {
      pieces += l.n;
      bad += l.defects;
    }
    const rev = pieces * o.item.price;
    M.shipped++;
    M.revenue += rev;
    M.leadSum += (this.t - o.cand.t) / 1440;
    this.dayRev[day] += rev;
    this.dayShip[day]++;
    const dueO = o.dueOrig ?? o.dueT;
    if (this.t <= dueO) {
      M.onTime++;
      this.dayOn[day]++;
    } else {
      M.lateDays += (this.t - dueO) / 1440;
    }
    this.removeActive(o);
    if (bad > 0) {
      const q = this.cfg.quality;
      const when = this.t + this.rng.range(q.claimDays[0], q.claimDays[1]) * 1440;
      this.at(when, () => this.claim(o, bad));
    }
  }

  /** 顧客のクレーム(見逃した不良が、出荷後に見つかる)。 */
  claim(o, bad) {
    const M = this.M;
    const q = this.cfg.quality;
    M.claims++;
    M.escapedDef += bad;
    M.defCost += bad * o.item.price;
    this.dayDef[this.day] += bad;
    this.dayDefCost[this.day] += bad * o.item.price;
    this.defectOvertime(o); // クレームの対応のため、今夜、残業する
    this.penalties.push({ customer: o.customer, until: this.t + q.trustDays * 1440, p: q.trustPenalty });
    this.traceOut(o);
    // 作り直しの特急の注文(売上なし)
    const c = { id: ++this.internalSeq, item: o.item.id, customer: o.customer, lots: 1, rush: true, supplied: false };
    const re = this.makeOrder(c, true);
    re.pieces = bad;
    re.accT = this.t;
    re.dueT = this.cal.endOfDay(this.cal.day(this.cal.addWorkdays(this.t, this.cfg.shipping.rework.days)));
    re.dueSched = re.dueT;
    re.remHours = 0;
    re.estHours = 0;
    this.active.push(re);
    const lot = this.makeLot(re, 0, Math.max(1, bad));
    lot.remake = true;
    re.lots.push(lot);
    M.remakes++;
    this.remakeMaterial(lot, re);
  }

  // ---- 人・フォークリフト ----
  stepPeople() {
    const dt = this.dt;
    const on = this.shift >= 0;
    if (on) {
      for (const w of this.workers) {
        if ((w.state === 'search' || w.state === 'drive') && w.rem > 0) {
          w.rem -= dt;
          this.pt(w.state, dt);
          if (w.rem <= 0 && w.state === 'search') w.state = 'idle';
        }
      }
      for (const f of this.forklifts) {
        if (f.state !== 'move') continue;
        f.rem -= dt;
        if (f.rem <= 0) {
          const tk = f.task;
          f.state = 'idle';
          f.task = null;
          if (f.worker) {
            f.worker.state = 'idle';
            f.worker = null;
          }
          if (!tk.lot.canceled) {
            tk.lot.loc = tk.to;
            tk.cb();
          }
        }
      }
    }
  }

  freeWorkers() {
    const out = [];
    if (this.shift < 0) return out;
    for (const w of this.workers) if (w.shift === this.shift && w.state === 'idle') out.push(w);
    return out;
  }

  stepMachines() {
    const dt = this.dt;
    const prodOn = this.shift >= 0;
    const cal = this.cal;
    const q = this.cfg.equipment;
    const hazard = dt / (q.mtbfHours * 60);
    let crew = this.cfg.people.maintenance;
    const maintOn = this.officeOn;
    // 修理 → 定期保全の順で、保守の人を使う
    for (const m of this.machines) {
      if (m.state !== 'broken') continue;
      this.M.downMin += dt;
      let progress = false;
      if (maintOn && crew > 0) {
        crew--;
        progress = true;
      } else if (m.minor && prodOn) {
        progress = true;
      }
      if (progress) {
        m.repair -= dt;
        if (m.repair <= 0) m.state = 'run';
      }
    }
    for (const m of this.machines) {
      if (m.state !== 'maint') continue;
      if (maintOn && crew > 0) {
        crew--;
        m.rem -= dt;
        if (m.rem <= 0) m.state = 'idle';
      }
    }
    for (const m of this.machines) {
      if (m.state === 'idle' && m.pendingMaint && maintOn && crew > 0) {
        crew--;
        m.pendingMaint = false;
        m.state = 'maint';
        m.rem = q.maintMinutes;
        this.M.maints++;
      }
    }
    void cal;
    let att = 0;
    for (const m of this.machines) {
      // 画面の平滑化のため、状態ごとの時間を積む
      if (m.state === 'broken') m.downAcc += dt;
      else if (m.state === 'maint') m.maintAcc += dt;
      else if (m.state !== 'idle') m.busyAcc += dt;
      switch (m.state) {
        case 'pre':
          att++;
          if (prodOn) {
            m.rem -= dt;
            if (m.rem <= 0) {
              if (m.worker) {
                m.worker.state = 'idle';
                m.worker.machine = null;
                m.worker = null;
              }
              m.state = 'run';
              m.rem = this.runMin(m.lot);
              m.auto = m.lot.order.item.route[m.lot.step].auto;
            }
          }
          break;
        case 'run':
          if (!m.auto) att++;
          if (m.auto || prodOn) {
            m.rem -= dt;
            m.runAcc += dt;
            if (m.rng.next() < hazard) {
              m.state = 'broken';
              m.repair = m.rng.range(q.repair[0], q.repair[1]);
              m.minor = m.rng.chance(q.minorRatio);
              this.M.failures++;
            } else if (m.rem <= 0) {
              m.state = 'done';
            }
          }
          break;
        case 'done':
          if (!m.auto) att++;
          break;
        case 'post':
          att++;
          if (prodOn) {
            m.rem -= dt;
            if (m.rem <= 0) this.finishOp(m);
          }
          break;
        default:
          break;
      }
    }
    this.attended = att;
  }

  finishOp(m) {
    const lot = m.lot;
    const item = lot.order.item;
    const st = item.route[lot.step];
    if (m.worker) {
      m.worker.state = 'idle';
      m.worker.machine = null;
      m.worker = null;
    }
    m.state = 'idle';
    m.lot = null;
    m.lastItem = item.id;
    this.itemSeen.add(item.id);
    if (lot.canceled) return;
    const o = lot.order;
    const h = (st.pieceMin * lot.n + 30) / 60;
    o.remHours = Math.max(0, o.remHours - h);
    this.doneHours += h;
    lot.step++;
    lot.loc = m.type;
    this.advance(lot);
  }

  dispatch() {
    if (this.shift < 0) return;
    const free = this.freeWorkers();
    if (free.length === 0) return;
    const cfgp = this.cfg.people;
    const slotCap = cfgp.slotsPerWorker * (cfgp.production / 2);
    const cal = this.cal;
    void cal;
    // フォークリフト(運転する人が要る)
    for (const f of this.forklifts) {
      if (this.transportQ.length === 0 || free.length === 0) break;
      if (f.state !== 'idle') continue;
      const w = free.pop();
      let tk = null;
      while (this.transportQ.length && !tk) {
        const x = this.transportQ.shift();
        if (!x.lot.canceled) tk = x;
      }
      if (!tk) {
        free.push(w);
        break;
      }
      const a = center(this.layout, tk.from);
      const b = center(this.layout, tk.to);
      const min = manhattan(a, b) / (this.cfg.equipment.forkliftSpeed * 60) + 4;
      f.state = 'move';
      f.task = tk;
      f.worker = w;
      f.total = f.rem = Math.max(2, min * this.fac(w.newcomer));
      f.from = a;
      f.to = b;
      w.state = 'drive';
      w.rem = 0;
    }
    // 作業が終わった設備の片づけ(降ろし・実績の記録)
    for (const m of this.machines) {
      if (m.state !== 'done' || free.length === 0) continue;
      const w = free.pop();
      const f = this.fac(w.newcomer);
      m.worker = w;
      w.state = 'post';
      w.machine = m;
      m.state = 'post';
      const V = this.V;
      const record = V.scanMin > 0 ? V.scanMin : V.recordMin;
      const lot = m.lot;
      const walk = lot.big ? 0 : manhattan({ x: m.x, y: m.y }, center(this.layout, lot.order.item.route[lot.step + 1] ? lot.order.item.route[lot.step + 1].type || 'inspq' : 'inspq')) / this.rngWalk;
      const base = this.cfg.process.handlingMin + record + Math.min(walk, 3);
      m.rem = Math.max(2, base * f);
      this.pt(V.scanMin > 0 ? 'scan' : 'record', record * f);
      this.pt('handling', (m.rem - record * f));
    }
    // 新しい作業の開始
    let att = this.attended;
    for (const m of this.machines) {
      if (free.length === 0 || att >= slotCap) break;
      if (m.state !== 'idle' || m.pendingMaint) continue; // 保全の順番の設備は、新しい作業をしない
      const qu = this.queues[m.type];
      if (qu.length === 0) continue;
      const lot = this.pick(qu);
      if (!lot) continue;
      const w = free.pop();
      if (this.startPre(m, lot, w)) att++;
      else continue;
    }
  }

  /** 待ちの列から、納期の早いものを選ぶ。 */
  pick(qu) {
    let best = -1;
    let bo = null;
    for (let i = 0; i < qu.length; i++) {
      const l = qu[i];
      if (l.canceled || l.availableAt > this.t) continue;
      if (best < 0) {
        best = i;
        bo = l;
        continue;
      }
      const a = l.order;
      const b = bo.order;
      if (a.dueSched < b.dueSched || (a.dueSched === b.dueSched && (a.id < b.id || (a.id === b.id && l.idx < bo.idx)))) {
        best = i;
        bo = l;
      }
    }
    if (best < 0) return null;
    qu.splice(best, 1);
    return bo;
  }

  startPre(m, lot, w) {
    const V = this.V;
    const item = lot.order.item;
    const st = item.route[lot.step];
    const f = this.fac(w.newcomer);
    this.qWork[m.type] -= st.pieceMin * lot.n;
    const M = this.M;
    // 探す(紙)/ 読み取る(アプリ)
    let search = 0;
    let scan = 0;
    if (V.searchMin[1] > 0) {
      search = this.rng.range(V.searchMin[0], V.searchMin[1]);
      M.searches++;
      if (this.rng.chance(V.lostLotProb)) {
        // 見つからない: 探しているうちに時間が過ぎ、ロットは後で見つかる
        M.lostLots++;
        w.state = 'search';
        w.rem = Math.max(2, search * f);
        this.pt('search', w.rem);
        lot.availableAt = this.t + V.lostLotMin;
        this.queues[m.type].push(lot);
        this.qWork[m.type] += st.pieceMin * lot.n;
        return false;
      }
    }
    if (V.scanMin > 0) {
      scan = V.scanMin;
      if (this.rng.chance(V.misread)) {
        scan += V.scanMin;
        M.misreads++;
      }
      if (!lot.started) scan += V.labelMin;
    }
    lot.started = true;
    const quick = m.lastItem === item.id;
    let setup = quick ? this.cfg.process.quickSetup : st.setup;
    if (!quick && !this.itemSeen.has(item.id)) setup *= this.cfg.process.newItemSetupFactor;
    const walk = manhattan(center(this.layout, lot.loc), { x: m.x, y: m.y }) / this.rngWalk;
    const load = this.cfg.process.handlingMin;
    const total = Math.max(2, (search + scan + setup + walk + load) * f);
    this.pt('search', search * f);
    this.pt('scan', scan * f);
    this.pt('setup', setup * f);
    this.pt('handling', (walk + load) * f);
    m.state = 'pre';
    m.rem = total;
    m.lot = lot;
    m.worker = w;
    m.auto = false;
    w.state = 'pre';
    w.machine = m;
    lot.state = 'op';
    return true;
  }

  updateInspMachines() {
    let n = this.desk.insp.busy;
    for (const m of this.inspMachines) {
      m.busy = n > 0;
      if (n > 0) n--;
    }
  }

  // ---- 状況(画面・結果) ----
  sumDays(arr, from, to) {
    let s = 0;
    for (let d = Math.max(from, 0); d <= to; d++) s += arr[d];
    return s;
  }

  summary() {
    const d = this.day;
    const base = this.dayBase;
    const from30 = Math.max(base, d - 29);
    const M = this.M;
    const months = Math.max(1, (d - base) / 30.4375); // 残業の月平均の分母(最初の 1 か月は、1 か月として割る)
    const rev = this.sumDays(this.dayRev, base, d);
    const rev30 = this.sumDays(this.dayRev, from30, d);
    const ship = this.sumDays(this.dayShip, base, d);
    const ship30 = this.sumDays(this.dayShip, from30, d);
    const on = this.sumDays(this.dayOn, base, d);
    const on30 = this.sumDays(this.dayOn, from30, d);
    const def = this.sumDays(this.dayDef, base, d);
    const def30 = this.sumDays(this.dayDef, from30, d);
    const prod = this.sumDays(this.dayProd, base, d);
    const prod30 = this.sumDays(this.dayProd, from30, d);
    const defCost = this.sumDays(this.dayDefCost, base, d);
    const defCost30 = this.sumDays(this.dayDefCost, from30, d);
    let wip = 0;
    for (const o of this.active) wip += o.lots.length;
    const prodMin = Math.max(1, (this.cal.cum[d + 1] - this.cal.cum[base + 1]) * 960 * this.machines.length);
    let run = 0;
    for (const m of this.machines) run += m.runAcc;
    return {
      rev, rev30, ship, ship30, on, on30,
      otr: ship ? on / ship : null, otr30: ship30 ? on30 / ship30 : null,
      def, def30, prod, prod30, defRate: prod ? def / prod : 0, defRate30: prod30 ? def30 / prod30 : 0,
      defCost, defCost30, wip, activeOrders: this.active.length, months, late: this.lateCount, delayDays: this.delayDays,
      util: run / prodMin, accepted: M.accepted, rejected: M.rejected, acceptedOver: M.acceptedOver,
      avgLead: M.shipped ? M.leadSum / M.shipped : 0, avgLate: M.shipped - M.onTime > 0 ? M.lateDays / (M.shipped - M.onTime) : 0,
      pDefect: this.pDefect(), M,
    };
  }
}
