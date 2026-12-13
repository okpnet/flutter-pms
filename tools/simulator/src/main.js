// 画面の入口。inputset.yaml を読み込み、止めた状態で開く(再生ボタンで始める。再生と一時停止は、1 つのボタンで切り替える)。
import jsyaml from '../vendor/js-yaml.mjs'; // ブラウザ用のまとめ(build.js)では、vendor/js-yaml.min.js の jsyaml を使う
import { createPair } from './engine/index.js';
import { createView, LEGEND } from './view2d/view2d.js';
import { createPanel } from './view2d/panel.js';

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
