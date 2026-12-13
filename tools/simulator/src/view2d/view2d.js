// 2D の描画(Canvas)。エンジン(src/engine)の状態を読むだけで、書き換えない。
// 将来 3D にするときは、同じ形(createView(canvas) → { draw(sim) })の src/view3d を作って差し替える。

const COLORS = {
  bg: '#f8fafc', zone: '#eef2f7', zoneLine: '#cbd5e1', text: '#475569', island: '#e2e8f0',
  idle: '#cbd5e1', pre: '#fbbf24', run: '#22c55e', auto: '#14b8a6', paused: '#bbf7d0',
  done: '#f59e0b', post: '#fbbf24', broken: '#ef4444', maint: '#3b82f6',
  worker: '#1d4ed8', newcomer: '#f97316', forklift: '#a16207', late: '#dc2626', night: 'rgba(15,23,42,0.18)',
};

export const LEGEND = [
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

export function createView(canvas) {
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
