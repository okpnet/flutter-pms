// 条件の既定値。`inputset.yaml` の値で上書きする(欠けた値は既定値)。
// 値の意味は `CLAUDE.md` の「追加する条件」。

export const DEFAULTS = {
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

export function deepMerge(base, over) {
  if (over === null || over === undefined) return base;
  if (Array.isArray(base) || typeof base !== 'object' || base === null) return over;
  if (typeof over !== 'object' || Array.isArray(over)) return over;
  const out = { ...base };
  for (const k of Object.keys(over)) out[k] = deepMerge(base[k], over[k]);
  return out;
}

export function makeConfig(input) {
  return deepMerge(DEFAULTS, input || {});
}
