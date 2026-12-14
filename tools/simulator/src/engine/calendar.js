// 時間は、開始日の 0:00 からの分(整数)。開始日は月曜。

export class Calendar {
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
