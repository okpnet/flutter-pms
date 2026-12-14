// 自動生成(node build.js)。直接編集しない。元は src/ と inputset.yaml。
(function () {
'use strict';
// inputset.yaml を読み込めないとき(file:// で開いたとき)に使う、ビルド時の条件。
const EMBEDDED_YAML = "# シミュレーターの条件。書かない項目は、src/engine/config.js の既定値。\n# 値の意味は CLAUDE.md の「追加する条件」。\nversion: 1\nseed: 12345            # 乱数の種(上下で共通)\nperiod:\n  years: 3             # 比較の単位(3 年)\n  warmupDays: 30       # 助走(集計しない)\n  startDate: \"2027-01-04\"   # 月曜\n\ncalendar:\n  workdaysPerMonth: 21   # 稼働日は月 21 日(0 = 月〜金から祝日を除く)\n\npeople:\n  sales: 10\n  planning: 5          # 生産管理\n  production: 90       # 製造(2 交代。各直 45 人)\n  maintenance: 10      # 設備保守\n  inspection: 5\n  shipping: 5\n  newcomerRatio: 0.2   # 新人の割合(動作が 2〜3 倍)\n\nequipment:\n  machines: { cutting: 8, turning: 8, milling: 8, grinding: 6, drilling: 4, welding: 3, assembly: 3 }\n  inspection: 20\n  forklifts: 2\n  autoRatio: 0.3       # 自動運転(無人)の工程の割合\n  maintMinutes: 240    # 月 1 回、各設備が 0.5 日(労働時間 8 時間の半分 = 240 分)停止する(保守の人が付く)\n\nprocess:\n  ratePerMin: 100      # 工数単価(円/分)。工程の時間 = 工程単価 ÷ これ\n\norder:\n  drainDays: 0         # 最後の注文の締め(0 = 終了まで注文が来る。期間内に出荷した分だけが売上。仕掛は売上にしない)\n  lotSize: 10\n  lots: [2, 50]        # 注文 = 20〜500 個\n  price: [2000, 200000]\n  rush: 0.05           # 特急\n  shorten: 0.05        # 納期短縮の要求\n  cancel: 0.01         # キャンセル(注文ごと 1%)\n  arrivalLoad: 1.0     # 到着する注文の量(キャパに対する割合)\n  suppliedRatio: 0.6   # 顧客の支給品\n\nsales:\n  overCapacityAccept: 0.2   # キャパオーバーでも、売上が目標に届かないとき受注する確率\n  targetAnnual: 5000000000  # 売上の目標値(1 年 50 億円。月に割って、月初からの進捗で判定)\n\nquality:\n  baseDefect: 0.0005        # 初期の不良(1 個あたり 0.05%)\n  perDelayDay: 0.00005      # 遅延が続く 1 日ごとに +0.005%\n  cap: 0.0005               # 上限 +0.05%\n  scale: 1                  # 不良の率の倍率(差を見やすくしたいときに上げる)\n  sample: 3                 # 抜き取り(1 ロット 3 個)\n\n# 残業(2 直が 24:00 から 2 時間)。不良と納期遅れで残業する。残業の夜が続くほど、不良の確率が増える。\novertime:\n  defectMultiple: 0         # 0 = 「不良の確率が初期値の何倍を超えたら」の判定はしない\n  minutes: 120\n  defectPerDay: 0.00005     # 残業の夜が続く 1 稼働日ごとに、不良の確率に +0.005 ポイント(残業のない稼働日で 0 に戻る)\n  defectCap: 0.03           # その増加分の上限(3%。仮置き)\n\n# 納期遅れへの対応(条件 42〜45)\npolicy:\n  mrpOnDefect: true             # 不良が出たら、作り直しの材料を再 MRP で手配する\n  overtimeLateRate: 0.05        # 納期遅延率(遅れの注文 ÷ 受注中の注文)が 5% を超えた夕方に、納期遅れの残業をする\n  defectOvertimeSlackDays: 5    # 不良の残業は、作り直す注文の納期までの余裕が 5 営業日未満のときだけ\n  overtimeMonthlyCapHours: 40   # 残業の月の上限(時間)\n\n# 上下の差(紙・エクセル / pms_app)は、config.js の variants。ここで上書きできる。\nvariants:\n  paper:\n    mrpError: 0.4           # エクセルの手計算で間違える確率\n    handoff: { base: 30, perMillion: 10, cap: 480 }   # 営業 → 生産管理の伝票回し(分)= base + 注文金額(百万円)× perMillion\n  app:\n    mrpError: 0\n    handoff: { base: 5, perMillion: 1, cap: 60 }\n";
// ---- src/engine/rng.js ----
// 乱数(種を指定でき、同じ種なら同じ列になる)。
// 同じ対象(注文・ロット・設備)には、種と名前から作った専用の列を使い、上下の比較で条件をそろえる。

function hash32(...parts) {
  let h = 2166136261 >>> 0;
  for (const p of parts) {
    const s = String(p);
    for (let i = 0; i < s.length; i++) {
      h ^= s.charCodeAt(i);
      h = Math.imul(h, 16777619) >>> 0;
    }
    h ^= 0x9e3779b9;
    h = Math.imul(h ^ (h >>> 15), 2246822507) >>> 0;
  }
  return h >>> 0;
}

class Rng {
  constructor(seed) {
    this.s = (seed >>> 0) || 1;
  }
  next() {
    let t = (this.s += 0x6d2b79f5);
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  range(a, b) {
    return a + (b - a) * this.next();
  }
  /** a〜b の整数(両端を含む)。 */
  int(a, b) {
    return a + Math.floor(this.next() * (b - a + 1));
  }
  chance(p) {
    return this.next() < p;
  }
  pick(arr) {
    return arr[Math.floor(this.next() * arr.length)];
  }
  logUniform(a, b) {
    return Math.exp(this.range(Math.log(a), Math.log(b)));
  }
  /** 重みに比例して添字を選ぶ。 */
  weighted(weights) {
    let sum = 0;
    for (const w of weights) sum += w;
    let x = this.next() * sum;
    for (let i = 0; i < weights.length; i++) {
      x -= weights[i];
      if (x < 0) return i;
    }
    return weights.length - 1;
  }
  poisson(lambda) {
    const l = Math.exp(-lambda);
    let k = 0;
    let p = 1;
    do {
      k++;
      p *= this.next();
    } while (p > l);
    return k - 1;
  }
}

function rngFor(seed, ...keys) {
  return new Rng(hash32(seed, ...keys));
}

function clamp(x, a, b) {
  return Math.min(b, Math.max(a, x));
}


// ---- src/engine/config.js ----
// 条件の既定値。`inputset.yaml` の値で上書きする(欠けた値は既定値)。
// 値の意味は `CLAUDE.md` の「追加する条件」。

const DEFAULTS = {
  version: 1,
  seed: 12345,
  dt: 2, // 1 ステップの分(人の動作の最小 2 分)
  period: { years: 3, warmupDays: 30, startDate: '2027-01-04' }, // 開始日は月曜
  calendar: {
    workdaysPerMonth: 21, // 稼働日は、月 21 日(0 = 月〜金から祝日・休日を除く)
    holidays: [
      '01-01', '01-02', '01-03', '04-29', '05-03', '05-04', '05-05',
      '08-13', '08-14', '08-15', '08-16', '12-29', '12-30', '12-31',
    ],
    // 分(0:00 からの分)。break は休憩。
    shifts: {
      early: { start: 360, end: 900, break: [600, 660] },
      late: { start: 900, end: 1440, break: [1140, 1200] },
      day: { start: 510, end: 1050, break: [720, 780] },
    },
  },
  people: {
    sales: 10, planning: 5, production: 90, maintenance: 10, inspection: 5, shipping: 5,
    newcomerRatio: 0.2, newcomerFactor: [2, 3], walkSpeed: 1.2, slotsPerWorker: 2,
  },
  equipment: {
    machines: { cutting: 8, turning: 8, milling: 8, grinding: 6, drilling: 4, welding: 3, assembly: 3 },
    inspection: 20, forklifts: 2, forkliftSpeed: 2,
    mtbfHours: 480, repair: [30, 240], minorRatio: 0.3, maintMinutes: 240, autoRatio: 0.3,
  },
  // 不良の確率が初期値の何倍を超えたら、2 直が残業して(24:00 から)遅れの解消をもくろむか
  overtime: { defectMultiple: 3, minutes: 120, defectPerDay: 0, defectCap: 0.05 }, // defectPerDay: 残業の夜が続く 1 稼働日ごとに、不良の確率に足す量(0 = 足さない)。defectCap: その上限
  market: { customers: 20, suppliers: 30, contractors: 20, items: 500, carriers: 5, topCustomers: 5, topShare: 0.6 },
  order: {
    lotSize: 10, lots: [2, 50], price: [2000, 200000], size: [10, 1000],
    rush: 0.05, rushDivisor: 3, shorten: 0.05, shortenCut: [0.2, 0.5], cancel: 0.01,
    arrivalLoad: 1.0, drainDays: 60, newItemRatio: 0.3, stdLeadDays: 20, surfaceExtra: 5, specialExtra: 10,
    surfaceRatio: 0.3, specialRatio: 0.05, suppliedRatio: 0.6, bigSize: 300,
  },
  process: {
    machiningRatio: 0.4, ratePerMin: 100, // 工数単価(円/分)
    procs: [3, 8], setup: [15, 90], quickSetup: 5,
    newItemSetupFactor: 1.5, handlingMin: 2,
    outsource: { surface: [3, 5], special: [5, 10], overflow: [3, 7], overflowWaitDays: 3 },
  },
  material: {
    purchaseLate: { prob: 0.1, days: [1, 5] }, purchaseShort: { prob: 0.02, days: 5 },
    supplyLead: [3, 10], supplyLate: { prob: 0.08, days: [1, 7] }, supplyShort: { prob: 0.01, days: 7 },
    rushFactor: 0.5, errorDays: [2, 7],
  },
  sales: { overCapacityAccept: 0.2, targetAnnual: 5000000000, planningUtil: 0.95, capacityUtil: 0.85 },
  // 納期遅延の罰(どちらも、既定は無し)。lateCancel = 納期を graceDays 日過ぎても出荷できない注文を、顧客が prob の確率で取り消す。
  // dropOvertimeHours = 直近 30 日の残業が、この時間を超えているあいだ、新しい注文を取りこぼす(0 = しない)。
  // dropMonthlyOvertimeHours = その月の残業の合計が、この時間を超えたら、その月の残りの注文を取りこぼす(0 = しない)。
  penalty: { lateCancel: { prob: 0, graceDays: 7 }, dropOvertimeHours: 0, dropMonthlyOvertimeHours: 0 },
  // 納期遅れへの対応(既定は無し)。dueExtendMaxDays = 納期遅れが出ている夕方ごとに、遅れていない他の注文の納期を 1 日ずつ、最大この日数まで延ばす(遵守率は、もとの納期で数える)。
  // mrpOnDefect = 不良の作り直しの材料を、再 MRP で手配する(生産管理の机で計算。正しければ 1 営業日で届く。間違えると(紙は 40%)、材料の遅れの日数(material.errorDays)かかる)。false = 一律 3 営業日(shipping.rework.materialDays)。
  // overtimeLateRate = 納期遅延率(遅れの注文 ÷ 受注中の注文)がこれを超えた夕方に、納期遅れの残業をする(0 = 遅れの注文が 1 件でもあれば)。
  // defectOvertimeSlackDays = 不良の残業は、作り直す注文の納期までの余裕(営業日)が、この日数より少ないとき(納期を過ぎているときを含む)だけにする(0 = 不良が出たら、いつも残業)。
  // saturdayOnLate = 金曜の夕方に納期遅れがあれば、土曜に出勤する(週 6 勤)。dropLateRate = 納期遅延率(遅れの注文 ÷ 受注中の注文)がこれを超えているあいだ、新しい注文を取りこぼす。
  // overtimeMonthlyCapHours = 残業の月の上限(時間。0 = 上限なし)。
  policy: { mrpOnDefect: false, defectOvertimeSlackDays: 0, overtimeLateRate: 0, dueExtendMaxDays: 0, saturdayOnLate: false, dropLateRate: 0, overtimeMonthlyCapHours: 0 },
  quality: {
    baseDefect: 0.0005, perDelayDay: 0.00005, cap: 0.0005, scale: 1,
    sample: 3, claimDays: [5, 30], trustPenalty: 0.05, trustDays: 90,
    sortMinPerPiece: 8, inspBaseMin: 6, inspSizeMin: 10, // 抜き取り 1 個の検査 = base + size/1000 × sizeMin
  },
  shipping: { trips: [660, 960], packMinPerLot: 4, rework: { days: 10, materialDays: 3 } },
  variants: {
    paper: {
      label: 'pms_appなし(紙伝票・エクセル)',
      orderEntryMin: 20, entryError: 0.01, mrpMin: [30, 60], mrpError: 0.4,
      handoff: { base: 30, perMillion: 10, cap: 480 }, // 営業 → 生産管理の伝票回し(分)= base + 注文金額(百万円)× perMillion
      searchMin: [5, 20], lostLotProb: 0.02, lostLotMin: 240, recordMin: 2, scanMin: 0, labelMin: 0, misread: 0,
      batchRelease: true, instructionLost: 0.01, changeMiss: 0.03,
      loadSnapshot: true, loadError: 0.15, detectLagDays: [0, 1],
      transcribeShip: true, traceMin: [30, 60], suspectLots: 5,
      inquiryProb: 0.2, inquiryMin: [5, 10],
    },
    app: {
      label: 'pms_appあり(バーコード・ラベル)',
      orderEntryMin: 10, entryError: 0.01, mrpMin: [5, 5], mrpError: 0,
      handoff: { base: 5, perMillion: 1, cap: 60 },
      searchMin: [0, 0], lostLotProb: 0, lostLotMin: 0, recordMin: 2, scanMin: 2, labelMin: 2, misread: 0.005,
      batchRelease: false, instructionLost: 0, changeMiss: 0,
      loadSnapshot: false, loadError: 0, detectLagDays: [0, 0],
      transcribeShip: false, traceMin: [3, 3], suspectLots: 2,
      inquiryProb: 0.05, inquiryMin: [2, 2],
    },
  },
};

function deepMerge(base, over) {
  if (over === null || over === undefined) return base;
  if (Array.isArray(base) || typeof base !== 'object' || base === null) return over;
  if (typeof over !== 'object' || Array.isArray(over)) return over;
  const out = { ...base };
  for (const k of Object.keys(over)) out[k] = deepMerge(base[k], over[k]);
  return out;
}

function makeConfig(input) {
  return deepMerge(DEFAULTS, input || {});
}


// ---- src/engine/calendar.js ----
// 時間は、開始日の 0:00 からの分(整数)。開始日は月曜。

class Calendar {
  constructor(cfg, horizonDays) {
    const [y, m, d] = cfg.period.startDate.split('-').map(Number);
    this.startMs = Date.UTC(y, m - 1, d);
    this.days = horizonDays + 120;
    this.sh = cfg.calendar.shifts;
    const hol = new Set(cfg.calendar.holidays);
    const n = this.days;
    this.workday = new Uint8Array(n);
    this.cum = new Int32Array(n + 1); // cum[d+1] = d 日目までの稼働日数
    this.monthKey = new Int32Array(n);
    this.wdOfMonth = new Int32Array(n); // その月の何稼働日目か
    this.wdInMonth = new Int32Array(n);
    this.wdDay = []; // k 番目(0 始まり)の稼働日の日付の番号
    let wdCount = 0;
    const fixed = cfg.calendar.workdaysPerMonth > 0 ? this.fixedMonthly(cfg.calendar.workdaysPerMonth, hol, n) : null;
    for (let i = 0; i < n; i++) {
      const dt = new Date(this.startMs + i * 86400000);
      const dow = (dt.getUTCDay() + 6) % 7;
      const mm = String(dt.getUTCMonth() + 1).padStart(2, '0');
      const dd = String(dt.getUTCDate()).padStart(2, '0');
      const isW = (fixed ? fixed[i] : dow < 5 && !hol.has(`${mm}-${dd}`)) ? 1 : 0;
      this.workday[i] = isW;
      this.cum[i + 1] = this.cum[i] + isW;
      if (isW) this.wdDay.push(i);
      this.monthKey[i] = dt.getUTCFullYear() * 12 + dt.getUTCMonth();
      if (i === 0 || this.monthKey[i] !== this.monthKey[i - 1]) wdCount = 0;
      if (isW) wdCount++;
      this.wdOfMonth[i] = wdCount;
    }
    for (let i = n - 1; i >= 0; i--) {
      this.wdInMonth[i] =
        i < n - 1 && this.monthKey[i] === this.monthKey[i + 1] ? this.wdInMonth[i + 1] : this.wdOfMonth[i];
    }
  }

  /** 月ごとに、稼働日がちょうど k 日になるようにする。月〜金から祝日を除き、多いときは等間隔に間引き、足りないときは土曜を足す。 */
  fixedMonthly(k, hol, n) {
    const res = new Uint8Array(n);
    const months = new Map();
    for (let i = 0; i < n; i++) {
      const dt = new Date(this.startMs + i * 86400000);
      const key = dt.getUTCFullYear() * 12 + dt.getUTCMonth();
      const dow = (dt.getUTCDay() + 6) % 7;
      const mm = String(dt.getUTCMonth() + 1).padStart(2, '0');
      const dd = String(dt.getUTCDate()).padStart(2, '0');
      if (!months.has(key)) months.set(key, { wk: [], sat: [] });
      const g = months.get(key);
      if (hol.has(`${mm}-${dd}`)) continue;
      if (dow < 5) g.wk.push(i);
      else if (dow === 5) g.sat.push(i);
    }
    for (const g of months.values()) {
      let pick = g.wk;
      if (pick.length > k) {
        const m = pick.length;
        pick = Array.from({ length: k }, (_, j) => g.wk[Math.floor(((j + 0.5) * m) / k)]);
      } else if (pick.length < k) {
        pick = [...pick, ...g.sat.slice(0, k - pick.length)];
      }
      for (const i of pick) res[i] = 1;
    }
    return res;
  }

  day(t) {
    return Math.floor(t / 1440);
  }
  isWorkday(day) {
    return this.workday[day] === 1;
  }
  /** 生産の直。0 = 1 直、1 = 2 直、-1 = 誰もいない(休み・休憩・夜間)。 */
  prodShift(t, extra) {
    const d = Math.floor(t / 1440);
    if (!this.workday[d] && !(extra && extra[d])) return -1; // extra = 工場ごとの臨時の出勤日(休日出勤)
    const m = t - d * 1440;
    const e = this.sh.early;
    const l = this.sh.late;
    if (m >= e.start && m < e.end) return m >= e.break[0] && m < e.break[1] ? -1 : 0;
    if (m >= l.start && m < l.end) return m >= l.break[0] && m < l.break[1] ? -1 : 1;
    return -1;
  }
  officeOn(t) {
    const d = Math.floor(t / 1440);
    if (!this.workday[d]) return false;
    const m = t - d * 1440;
    const s = this.sh.day;
    return m >= s.start && m < s.end && !(m >= s.break[0] && m < s.break[1]);
  }
  /** n 稼働日後の始業(8:30)。n は 1 以上。 */
  addWorkdays(t, n) {
    const d = this.day(t);
    const k = this.cum[d + 1] + Math.max(1, n);
    const idx = Math.min(k - 1, this.wdDay.length - 1);
    return this.wdDay[idx] * 1440 + this.sh.day.start;
  }
  /** その日(または直前の稼働日)の終業の時刻。 */
  endOfDay(day) {
    let d = day;
    while (d > 0 && !this.workday[d]) d--;
    return d * 1440 + this.sh.day.end;
  }
  workdaysBetween(d0, d1) {
    if (d1 <= d0) return 0;
    return this.cum[Math.min(d1, this.days - 1) + 1] - this.cum[d0 + 1];
  }
  /** t 以降の最初の始業(8:30)。 */
  nextOfficeStart(t) {
    let d = this.day(t);
    const m = t - d * 1440;
    if (!(this.workday[d] && m <= this.sh.day.start)) d++;
    while (d < this.days - 1 && !this.workday[d]) d++;
    return d * 1440 + this.sh.day.start;
  }
  nextTrip(t, trips) {
    let d = this.day(t);
    for (let guard = 0; guard < 20; guard++, d++) {
      if (!this.workday[d]) continue;
      for (const m of trips) {
        const x = d * 1440 + m;
        if (x > t) return x;
      }
    }
    return t + 1440;
  }
  dateString(t) {
    const dt = new Date(this.startMs + Math.floor(t / 1440) * 86400000);
    const w = '日月火水木金土'[dt.getUTCDay()];
    const m = t - Math.floor(t / 1440) * 1440;
    const hh = String(Math.floor(m / 60)).padStart(2, '0');
    const mm = String(Math.floor(m % 60)).padStart(2, '0');
    return `${dt.getUTCFullYear()}-${String(dt.getUTCMonth() + 1).padStart(2, '0')}-${String(dt.getUTCDate()).padStart(2, '0')}(${w}) ${hh}:${mm}`;
  }
}


// ---- src/engine/layout.js ----
// 工場の平面図(単位はメートル。100 × 40 m = 4,000㎡)。島(同種の設備のまとまり)型。
// エンジン(距離の計算)と描画の両方が使う。

const TYPE_LABELS = {
  cutting: '切削', turning: '旋盤', milling: 'フライス', grinding: '研削',
  drilling: '穴あけ', welding: '溶接', assembly: '組立',
};

const ISLAND_ORIGIN = {
  cutting: [12, 2], turning: [30, 2], milling: [48, 2], grinding: [66, 2], drilling: [80, 2],
  welding: [12, 14], assembly: [26, 14],
};

function buildLayout(cfg) {
  const width = 100;
  const height = 40;
  const zones = {
    office: { x: 0, y: 0, w: 10, h: 12, label: '事務所' },
    mat: { x: 0, y: 14, w: 10, h: 26, label: '材料置き場' },
    wip: { x: 12, y: 24, w: 22, h: 7, label: '仕掛置き場' },
    inspq: { x: 36, y: 24, w: 10, h: 7, label: '検査待ち' },
    outq: { x: 48, y: 24, w: 10, h: 7, label: '外注待ち' },
    quar: { x: 60, y: 24, w: 8, h: 7, label: '隔離' },
    fg: { x: 12, y: 33, w: 26, h: 7, label: '完成品' },
    ship: { x: 86, y: 24, w: 14, h: 16, label: '出荷口' },
  };
  const machines = [];
  const islands = {};
  let id = 0;
  for (const [type, count] of Object.entries(cfg.equipment.machines)) {
    const [ox, oy] = ISLAND_ORIGIN[type] || [0, 0];
    const cols = count <= 3 ? count : Math.ceil(count / 2);
    const rows = Math.ceil(count / cols);
    islands[type] = { x: ox, y: oy, w: cols * 4, h: rows * 4, label: TYPE_LABELS[type] || type };
    for (let i = 0; i < count; i++) {
      machines.push({ id: id++, type, x: ox + (i % cols) * 4 + 2, y: oy + Math.floor(i / cols) * 4 + 2 });
    }
  }
  const inspection = [];
  const nIns = cfg.equipment.inspection;
  const cols = Math.ceil(nIns / 2);
  for (let i = 0; i < nIns; i++) {
    inspection.push({ id: i, x: 44 + (i % cols) * 4, y: 15 + Math.floor(i / cols) * 4 });
  }
  const insArea = { x: 42, y: 13, w: cols * 4 + 2, h: 10, label: '検査' };
  return { width, height, zones, islands, machines, inspection, insArea };
}

/** 場所の名前(区域・島)の中心。 */
function center(layout, key) {
  const z = layout.zones[key] || layout.islands[key] || (key === 'insp' ? layout.insArea : null);
  if (!z) return { x: 50, y: 20 };
  return { x: z.x + z.w / 2, y: z.y + z.h / 2 };
}

function manhattan(a, b) {
  return Math.abs(a.x - b.x) + Math.abs(a.y - b.y);
}


// ---- src/engine/factory.js ----
// 工場 1 つ分のシミュレーション(紙・エクセル、または pms_app)。
// 2 分ごとに進める。上下の画面は、同じ世界(品目・注文の列)から、この工場を 2 つ作って並べる。
// 描画は知らない(描画は src/view2d)。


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

class Sim {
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


// ---- src/engine/world.js ----
// 世界(品目・注文の列・暦・平面図)。種が同じなら、上下の 2 つの工場で同じものを使う。


const LOT_OVERHEAD_MIN = 30; // ロットごとの段取り・探す・記録などの手間(分。工数の見積り用)

function buildWorld(cfg) {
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


// ---- src/engine/index.js ----
// エンジンの入口(バレル)。ブラウザと Node の両方で使う。


/** 条件から、上下 2 つの工場を作る(同じ世界)。 */
function createPair(input) {
  const cfg = makeConfig(input);
  const world = buildWorld(cfg);
  return { cfg, world, paper: new Sim(cfg, world, 'paper'), app: new Sim(cfg, world, 'app') };
}


// ---- src/view2d/view2d.js ----
// 2D の描画(Canvas)。エンジン(src/engine)の状態を読むだけで、書き換えない。
// 将来 3D にするときは、同じ形(createView(canvas) → { draw(sim) })の src/view3d を作って差し替える。

const COLORS = {
  bg: '#f8fafc', zone: '#eef2f7', zoneLine: '#cbd5e1', text: '#475569', island: '#e2e8f0',
  idle: '#cbd5e1', pre: '#fbbf24', run: '#22c55e', auto: '#14b8a6', paused: '#bbf7d0',
  done: '#f59e0b', post: '#fbbf24', broken: '#ef4444', maint: '#3b82f6',
  worker: '#1d4ed8', newcomer: '#f97316', forklift: '#a16207', late: '#dc2626', night: 'rgba(15,23,42,0.18)',
};

const LEGEND = [
  ['待ち', COLORS.idle], ['段取り・片づけ(人)', COLORS.pre], ['加工(人が付く)', COLORS.run],
  ['自動運転', COLORS.auto], ['人待ち・休憩中', COLORS.paused], ['故障', COLORS.broken], ['保全', COLORS.maint],
];

function stateColor(m, shift) {
  switch (m.state) {
    case 'pre': case 'post': return COLORS.pre;
    case 'run': return m.auto ? COLORS.auto : shift >= 0 ? COLORS.run : COLORS.paused;
    case 'done': return COLORS.done;
    case 'broken': return COLORS.broken;
    case 'maint': return COLORS.maint;
    default: return COLORS.idle;
  }
}

function mix(c1, c2, f) {
  const a = [parseInt(c1.slice(1, 3), 16), parseInt(c1.slice(3, 5), 16), parseInt(c1.slice(5, 7), 16)];
  const b = [parseInt(c2.slice(1, 3), 16), parseInt(c2.slice(3, 5), 16), parseInt(c2.slice(5, 7), 16)];
  return `rgb(${a.map((x, i) => Math.round(x + (b[i] - x) * f)).join(',')})`;
}

function createView(canvas) {
  const ctx = canvas.getContext('2d');
  let w = 0;
  let h = 0;
  let dpr = 1;
  let dirty = true; // 大きさが変わったときだけ、測り直す(毎回の測定は、画面の再計算を起こして遅くなる)
  if (typeof ResizeObserver !== 'undefined') new ResizeObserver(() => (dirty = true)).observe(canvas);
  // 速く進めているとき、設備の状態は画面の更新より速く入れ替わる。そこで、前回の描画からの時間の割合で色を決める。
  let lastT = -1;
  let lastBusy = [];
  let lastDown = [];
  let lastMaint = [];

  function resize() {
    if (!dirty && w > 0) return;
    dirty = false;
    const r = canvas.getBoundingClientRect();
    dpr = window.devicePixelRatio || 1;
    const nw = Math.max(50, Math.floor(r.width));
    const nh = Math.max(50, Math.floor(r.height));
    if (nw !== w || nh !== h || canvas.width !== Math.floor(nw * dpr)) {
      w = nw;
      h = nh;
      canvas.width = Math.floor(w * dpr);
      canvas.height = Math.floor(h * dpr);
    }
  }

  function countLots(sim) {
    const c = { mat: 0, wip: 0, op: 0, transport: 0, out: 0, inspq: 0, pack: 0, late: 0 };
    for (const o of sim.active) {
      const late = !o.internal && sim.t > o.dueT;
      for (const l of o.lots) {
        switch (l.state) {
          case 'mat': c.mat++; break;
          case 'queue': c.wip++; break;
          case 'op': c.op++; break;
          case 'transport': c.transport++; break;
          case 'out': c.out++; break;
          case 'inspq': case 'sort': c.inspq++; break;
          case 'pack': c.pack++; break;
          default: break;
        }
        if (late && l.state !== 'pack') c.late++;
      }
    }
    return c;
  }

  function draw(sim) {
    resize();
    const L = sim.layout;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = COLORS.bg;
    ctx.fillRect(0, 0, w, h);
    const pad = 6;
    const s = Math.min((w - pad * 2) / L.width, (h - pad * 2) / L.height);
    const ox = (w - L.width * s) / 2;
    const oy = (h - L.height * s) / 2;
    const X = (x) => ox + x * s;
    const Y = (y) => oy + y * s;
    const fs = Math.max(9, Math.min(13, s * 1.5));
    ctx.font = `${fs}px system-ui, "Yu Gothic UI", sans-serif`;
    ctx.textBaseline = 'top';

    // 建屋
    ctx.fillStyle = '#ffffff';
    ctx.strokeStyle = COLORS.zoneLine;
    ctx.lineWidth = 1.5;
    ctx.fillRect(X(0), Y(0), L.width * s, L.height * s);
    ctx.strokeRect(X(0), Y(0), L.width * s, L.height * s);

    const counts = countLots(sim);
    const zoneCount = { mat: counts.mat, wip: counts.wip, inspq: counts.inspq, outq: counts.out, fg: counts.pack };

    // 区域
    for (const [key, z] of Object.entries(L.zones)) {
      ctx.fillStyle = COLORS.zone;
      ctx.fillRect(X(z.x), Y(z.y), z.w * s, z.h * s);
      ctx.strokeStyle = COLORS.zoneLine;
      ctx.lineWidth = 1;
      ctx.strokeRect(X(z.x), Y(z.y), z.w * s, z.h * s);
      ctx.fillStyle = COLORS.text;
      const n = zoneCount[key];
      ctx.fillText(n === undefined ? z.label : `${z.label} ${n}`, X(z.x) + 3, Y(z.y) + 2);
    }
    // 島
    for (const [type, z] of Object.entries(L.islands)) {
      ctx.fillStyle = COLORS.island;
      ctx.fillRect(X(z.x), Y(z.y), z.w * s, z.h * s);
      ctx.fillStyle = COLORS.text;
      ctx.fillText(`${z.label} 待ち${sim.queues[type].length}`, X(z.x) + 2, Y(z.y + z.h) + 1);
    }
    const ia = L.insArea;
    ctx.fillStyle = COLORS.island;
    ctx.fillRect(X(ia.x), Y(ia.y), ia.w * s, ia.h * s);
    ctx.fillStyle = COLORS.text;
    ctx.fillText(`検査 ${sim.desk.insp.busy}/${sim.desk.insp.srv.length}`, X(ia.x) + 2, Y(ia.y + ia.h) + 1);

    // 設備(速く進めているときは、前回の描画からの稼働の割合で色を決める)
    const side = 3 * s;
    const dT = sim.t - lastT;
    const smooth = lastT >= 0 && dT > 90;
    for (const m of sim.machines) {
      if (smooth) {
        const busy = (m.busyAcc - (lastBusy[m.id] || 0)) / dT;
        const down = (m.downAcc - (lastDown[m.id] || 0)) / dT;
        const maint = (m.maintAcc - (lastMaint[m.id] || 0)) / dT;
        ctx.fillStyle = down > 0.3 ? COLORS.broken : maint > 0.3 ? COLORS.maint : mix(COLORS.idle, COLORS.run, Math.min(1, busy));
      } else {
        ctx.fillStyle = stateColor(m, sim.shift);
      }
      ctx.fillRect(X(m.x) - side / 2, Y(m.y) - side / 2, side, side);
      if (m.lot && m.state !== 'idle' && !m.lot.order.internal && sim.t > m.lot.order.dueT) {
        ctx.strokeStyle = COLORS.late;
        ctx.lineWidth = 2;
        ctx.strokeRect(X(m.x) - side / 2, Y(m.y) - side / 2, side, side);
      }
    }
    for (const m of sim.inspMachines) {
      ctx.fillStyle = m.busy ? COLORS.run : COLORS.idle;
      ctx.fillRect(X(m.x) - side / 2, Y(m.y) - side / 2, side, side);
    }

    // 人(製造)。速く進めているときは、1 人ずつではなく、人数で示す
    let idleIdx = 0;
    const wip = L.zones.wip;
    if (smooth) {
      let on = 0;
      let busyW = 0;
      for (const wk of sim.workers) {
        if (sim.shift === wk.shift) {
          on++;
          if (wk.state !== 'idle') busyW++;
        }
      }
      ctx.fillStyle = COLORS.worker;
      ctx.fillText(`作業者 ${busyW}/${on}`, X(wip.x) + 3, Y(wip.y) + 2 + fs * 1.4);
    }
    for (const wk of sim.workers) {
      if (smooth) break;
      const onDuty = sim.shift === wk.shift;
      if (!onDuty && wk.state === 'idle') continue;
      let x;
      let y;
      if (wk.machine) {
        x = wk.machine.x + 1.6;
        y = wk.machine.y - 1.6;
      } else if (wk.state === 'drive') {
        const f = sim.forklifts.find((q) => q.worker === wk);
        x = f ? f.to.x : wip.x + 2;
        y = f ? f.to.y : wip.y + 3;
      } else {
        x = wip.x + 1.5 + (idleIdx % 16) * 1.25;
        y = wip.y + 3 + Math.floor(idleIdx / 16) * 1.3;
        idleIdx++;
      }
      ctx.fillStyle = wk.newcomer ? COLORS.newcomer : COLORS.worker;
      ctx.beginPath();
      ctx.arc(X(x), Y(y), Math.max(2.2, s * 0.55), 0, Math.PI * 2);
      ctx.fill();
    }
    // フォークリフト
    for (const f of sim.forklifts) {
      if (smooth || f.state !== 'move' || !f.from) continue;
      const p = 1 - Math.max(0, f.rem) / Math.max(1, f.total);
      const x = f.from.x + (f.to.x - f.from.x) * p;
      const y = f.from.y + (f.to.y - f.from.y) * p;
      ctx.fillStyle = COLORS.forklift;
      ctx.fillRect(X(x) - s, Y(y) - s * 0.7, s * 2, s * 1.4);
    }
    // 事務所の人(営業・生産管理・出荷)
    const off = L.zones.office;
    const rows = [['営', sim.desk.sales], ['管', sim.desk.planning], ['出', sim.desk.ship]];
    rows.forEach(([lab, d], r) => {
      const y0 = off.y + 4 + r * 2.6;
      ctx.fillStyle = COLORS.text;
      ctx.fillText(lab, X(off.x) + 3, Y(y0) - fs * 0.5);
      d.srv.forEach((sv, i) => {
        ctx.fillStyle = sv.task ? COLORS.worker : '#cbd5e1';
        ctx.beginPath();
        ctx.arc(X(off.x + 2.8 + i * 0.7), Y(y0), Math.max(1.5, s * 0.28), 0, Math.PI * 2);
        ctx.fill();
      });
    });

    // 夜間・休日は少し暗くする
    const notOffice = !sim.officeOn;
    if (sim.shift < 0 && notOffice) {
      ctx.fillStyle = COLORS.night;
      ctx.fillRect(X(0), Y(0), L.width * s, L.height * s);
    }
    // 遅延中のロット
    if (counts.late > 0) {
      ctx.fillStyle = COLORS.late;
      ctx.fillText(`遅延中のロット ${counts.late}`, X(L.zones.ship.x) + 3, Y(L.zones.ship.y) + 2 + fs * 1.4);
    }
    ctx.fillStyle = COLORS.text;
    if (sim.machines.length) {
      lastT = sim.t;
      for (const m of sim.machines) {
        lastBusy[m.id] = m.busyAcc;
        lastDown[m.id] = m.downAcc;
        lastMaint[m.id] = m.maintAcc;
      }
    }
    const tonight = sim.dayOT[sim.day] ? '(今夜 残業)' : '';
    const phase = sim.overtimeNow ? '2直 残業' : sim.shift === 0 ? '1直' : sim.shift === 1 ? '2直' : sim.officeOn ? '事務所' : sim.cal.isWorkday(sim.day) ? '休憩・夜間' : '休日';
    ctx.fillStyle = sim.overtimeNow || tonight ? COLORS.newcomer : COLORS.text;
    ctx.fillText(`${phase}${tonight}  出荷 ${counts.pack ? '待ち' + counts.pack : ''}`, X(L.zones.ship.x) + 3, Y(L.zones.ship.y + L.zones.ship.h) - fs - 2);
  }

  return { draw };
}


// ---- src/view2d/panel.js ----
// 右側の指標のパネル(不良率・不良金額・納期遵守率・売上)。

function fmtYen(v) {
  const a = Math.abs(v);
  if (a >= 1e8) return `${(v / 1e8).toFixed(2)} 億円`;
  if (a >= 1e4) return `${(v / 1e4).toFixed(1)} 万円`;
  return `${Math.round(v).toLocaleString('ja-JP')} 円`;
}
const fmtPct = (v, d = 1) => (v === null || v === undefined ? '—' : `${(v * 100).toFixed(d)}%`);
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

function createPanel(el, label) {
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


// ---- src/main.js ----
// 画面の入口。inputset.yaml を読み込み、止めた状態で開く(再生ボタンで始める。再生と一時停止は、1 つのボタンで切り替える)。

const SPEEDS = { '1h': 60, '6h': 360, '1day': 1440, '1week': 10080, '1month': 43200, max: Infinity };
const LEVER_MIN = 30; // 分/秒
const LEVER_MAX = 432000; // 分/秒(300 日/秒)
const $ = (id) => document.getElementById(id);

function fmtSpeed(m) {
  if (m >= 1440) return `${(m / 1440).toFixed(m >= 14400 ? 0 : 1)} 日/秒`;
  if (m >= 60) return `${(m / 60).toFixed(1)} 時間/秒`;
  return `${Math.round(m)} 分/秒`;
}

let input = null;
let pair = null;
let views = null;
let panels = null;
let playing = false;
let speed = 1440; // 実時間 1 秒あたりに進める、工場の中の分。既定は 1 日/秒(速すぎると、設備の状態が速く入れ替わって見づらい)
let last = 0;
let carry = 0;
let notice = '';
let lastDraw = 0; // 描画は 30 回/秒まで
let lastPanel = 0; // 指標・時計の文字は 4 回/秒まで(DOM の書き換えが重いため)
const params = new URLSearchParams(location.search); // ?speed=max&pauseAt=300(確認用: 300 日目で止める)
const pauseAt = Number(params.get('pauseAt') || 0);
const autoplay = params.has('autoplay'); // ?autoplay: 開いたら再生する(確認用)
const bench = params.has('bench'); // ?bench: 1 フレームの処理時間(ミリ秒)を、上の文字に出す(確認用)
let benchStep = 0;
let benchDraw = 0;
let stepStart = 0;

async function loadInput() {
  // 配信(http)で開いたときは inputset.yaml を読み込む。file:// で直接開いたときは読み込めないため、
  // ビルド時の内蔵の条件で始める(最新の inputset.yaml を使うには、start.bat か「条件ファイルを選ぶ」)。
  try {
    const res = await fetch('inputset.yaml', { cache: 'no-store' });
    if (!res.ok) throw new Error(String(res.status));
    return jsyaml.load(await res.text());
  } catch (e) {
    if (typeof EMBEDDED_YAML === 'undefined') throw e;
    notice = 'inputset.yaml を読み込めないため、内蔵の条件で始めました(最新の inputset.yaml は、start.bat で開くか「条件ファイルを選ぶ」)。';
    return jsyaml.load(EMBEDDED_YAML);
  }
}

/** 描画の先(キャンバス)を、新しいものに取り替える(前の回の状態を引きずらない)。 */
function freshCanvas(id) {
  const old = $(id);
  const c = old.cloneNode(false);
  old.replaceWith(c);
  return c;
}

function start(newInput, play = false) {
  input = newInput;
  playing = false;
  syncSpeedButtons();
  $('status').textContent = '準備中(キャパを測っています)…';
  // 描画を先に更新させてから、重い準備をする
  setTimeout(() => {
    pair = createPair(input);
    views = [createView(freshCanvas('plan-paper')), createView(freshCanvas('plan-app'))];
    panels = [createPanel($('panel-paper'), pair.cfg.variants.paper.label), createPanel($('panel-app'), pair.cfg.variants.app.label)];
    const key = params.get('speed') || input.speed?.default;
    if (key && SPEEDS[key]) speed = SPEEDS[key];
    else if (key && Number(key) > 0) speed = Number(key); // 分/秒の数値でも指定できる
    carry = 0;
    last = performance.now();
    lastDraw = 0;
    lastPanel = 0;
    playing = play;
    syncSpeedButtons();
    $('status').textContent = notice;
    render(true);
  }, 30);
}

function drawPlans() {
  views[0].draw(pair.paper);
  views[1].draw(pair.app);
}

function updatePanels() {
  const sp = pair.paper.summary();
  const sa = pair.app.summary();
  panels[0].update(sp, pair.paper, { name: 'アプリ', s: sa });
  panels[1].update(sa, pair.app, { name: '紙', s: sp });
  const day = pair.paper.day;
  const total = pair.paper.horizon / 1440;
  setText($('clock'), pair.paper.cal.dateString(pair.paper.t) + (day < pair.paper.warmupDays ? '  (助走・集計しない)' : ''));
  $('progress').style.width = `${Math.min(100, (day / total) * 100)}%`;
  setText($('pace'), pair.paper.finished && pair.app.finished ? '終了' : '');
}

function setText(el, text) {
  if (el._t !== text) {
    el._t = text;
    el.textContent = text;
  }
}

/** 描画と文字の更新を、間引いて行う(毎回の再描画は、ちらつきと遅れのもと)。 */
function render(force) {
  if (!pair) return;
  const now = performance.now();
  if (force || now - lastDraw >= 33) {
    lastDraw = now;
    drawPlans();
  }
  if (force || now - lastPanel >= 250) {
    lastPanel = now;
    updatePanels();
  }
}

function frame(now) {
  requestAnimationFrame(frame);
  if (!pair) return;
  const dtReal = Math.min(0.1, (now - last) / 1000);
  last = now;
  if (pauseAt && pair.paper.day >= pauseAt && playing) {
    playing = false;
    syncSpeedButtons();
    render(true);
  }
  if (playing && pair.paper.finished && pair.app.finished) {
    playing = false; // 終わったら、ボタンは「再生」(押すと、最初から)
    syncSpeedButtons();
  }
  if (playing && !(pair.paper.finished && pair.app.finished)) {
    const sp = speed;
    const t0 = performance.now();
    stepStart = t0;
    if (sp === Infinity) {
      while (performance.now() - t0 < 8 && !(pair.paper.finished && pair.app.finished) && !(pauseAt && pair.paper.day >= pauseAt)) step();
    } else {
      carry += (sp * dtReal) / pair.cfg.dt;
      while (carry >= 1 && performance.now() - t0 < 8 && !(pauseAt && pair.paper.day >= pauseAt)) {
        step();
        carry -= 1;
      }
      if (carry > 1500) carry = 1500; // 間に合わないときは、遅れを溜めずに、実際の速さで進める
    }
  }
  const t1 = performance.now();
  render(false);
  if (bench) {
    benchStep = benchStep * 0.9 + (t1 - stepStart) * 0.1;
    benchDraw = benchDraw * 0.9 + (performance.now() - t1) * 0.1;
    $('pace').textContent = `計算 ${benchStep.toFixed(1)}ms / 描画 ${benchDraw.toFixed(1)}ms`;
  }
}

function step() {
  pair.paper.step();
  pair.app.step();
}

function syncSpeedButtons() {
  for (const b of document.querySelectorAll('[data-speed]')) b.classList.toggle('on', SPEEDS[b.dataset.speed] === speed);
  // レバー(対数): 30 分/秒 〜 10 か月/秒。最速は、レバーの右端の先(無限)
  const lever = $('speed');
  if (speed === Infinity) lever.value = lever.max;
  else lever.value = String(Math.round((Math.log(speed / LEVER_MIN) / Math.log(LEVER_MAX / LEVER_MIN)) * 1000));
  $('speedLabel').textContent = speed === Infinity ? '最速' : fmtSpeed(speed);
  $('play').textContent = playing ? '一時停止' : '再生';
}

function init() {
  const legend = $('legend');
  legend.innerHTML = LEGEND.map(([t, c]) => `<span><i style="background:${c}"></i>${t}</span>`).join('') +
    '<span><i class="dot" style="background:#1d4ed8"></i>作業者</span><span><i class="dot" style="background:#f97316"></i>新人</span><span><i style="background:#a16207"></i>フォークリフト</span><span><i class="ring"></i>遅延中のロットの設備</span>';
  $('play').addEventListener('click', () => {
    if (!pair) return;
    if (pair.paper.finished && pair.app.finished) {
      start(input, true); // 終わったあとの再生は、最初から
      return;
    }
    playing = !playing;
    syncSpeedButtons();
  });
  $('years').addEventListener('change', (e) => {
    const y = Math.max(1, Math.min(10, Math.round(Number(e.target.value))));
    e.target.value = y;
    start({ ...input, period: { ...(input.period || {}), years: y } }); // 年数を変えたら、最初から(止めた状態)
  });
  for (const b of document.querySelectorAll('[data-speed]')) {
    b.addEventListener('click', () => {
      speed = SPEEDS[b.dataset.speed];
      syncSpeedButtons();
    });
  }
  $('reset').addEventListener('click', () => start(input));
  $('pick').addEventListener('change', async (e) => {
    const f = e.target.files[0];
    if (!f) return;
    const inp = jsyaml.load(await f.text());
    $('seed').value = inp.seed ?? 12345;
    $('years').value = inp.period?.years ?? 3;
    start(inp);
  });
  $('seed').addEventListener('change', (e) => {
    const v = Number(e.target.value);
    if (Number.isFinite(v)) start({ ...input, seed: v });
  });
  $('speed').addEventListener('input', (e) => {
    // レバーを動かしている間は、右端の先(最速)にはならない
    speed = LEVER_MIN * Math.pow(LEVER_MAX / LEVER_MIN, Number(e.target.value) / 1000);
    $('speedLabel').textContent = fmtSpeed(speed);
    for (const b of document.querySelectorAll('[data-speed]')) b.classList.remove('on');
  });
  syncSpeedButtons();
  loadInput()
    .then((inp) => {
      $('seed').value = inp.seed ?? 12345;
      $('years').value = inp.period?.years ?? 3;
      start(inp, autoplay);
    })
    .catch((e) => {
      $('status').textContent = `${e.message}。ファイルを選んでください。`;
    });
  requestAnimationFrame(frame);
}

init();

})();
