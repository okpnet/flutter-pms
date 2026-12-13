// 工場の平面図(単位はメートル。100 × 40 m = 4,000㎡)。島(同種の設備のまとまり)型。
// エンジン(距離の計算)と描画の両方が使う。

export const TYPE_LABELS = {
  cutting: '切削', turning: '旋盤', milling: 'フライス', grinding: '研削',
  drilling: '穴あけ', welding: '溶接', assembly: '組立',
};

const ISLAND_ORIGIN = {
  cutting: [12, 2], turning: [30, 2], milling: [48, 2], grinding: [66, 2], drilling: [80, 2],
  welding: [12, 14], assembly: [26, 14],
};

export function buildLayout(cfg) {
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
export function center(layout, key) {
  const z = layout.zones[key] || layout.islands[key] || (key === 'insp' ? layout.insArea : null);
  if (!z) return { x: 50, y: 20 };
  return { x: z.x + z.w / 2, y: z.y + z.h / 2 };
}

export function manhattan(a, b) {
  return Math.abs(a.x - b.x) + Math.abs(a.y - b.y);
}
