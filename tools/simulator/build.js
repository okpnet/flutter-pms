// ブラウザ用に、src の ES モジュールを 1 本のスクリプト(simulator.bundle.js)にまとめる。
// file:// で index.html を直接開いても動くようにするため(ES モジュールと fetch は file:// では使えない)。
// src を直したら `node build.js` を実行する(テストが、最新かどうかを確かめる)。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const ORDER = [
  'src/engine/rng.js', 'src/engine/config.js', 'src/engine/calendar.js', 'src/engine/layout.js',
  'src/engine/factory.js', 'src/engine/world.js', 'src/engine/index.js',
  'src/view2d/view2d.js', 'src/view2d/panel.js', 'src/main.js',
];

export function buildBundle() {
  const parts = [];
  for (const f of ORDER) {
    const src = fs.readFileSync(path.join(here, f), 'utf8').replace(/\r\n/g, '\n');
    const out = [];
    for (const line of src.split('\n')) {
      if (/^import\s/.test(line)) continue; // 取り込みは、同じ範囲に置くので要らない
      if (/^export\s*\{/.test(line) || /^export\s*\*/.test(line)) continue; // 再公開は要らない
      out.push(line.replace(/^export\s+(default\s+)?/, ''));
    }
    parts.push(`// ---- ${f} ----\n${out.join('\n')}`);
  }
  const yaml = fs.readFileSync(path.join(here, 'inputset.yaml'), 'utf8').replace(/\r\n/g, '\n');
  return (
    `// 自動生成(node build.js)。直接編集しない。元は src/ と inputset.yaml。\n` +
    `(function () {\n'use strict';\n` +
    `// inputset.yaml を読み込めないとき(file:// で開いたとき)に使う、ビルド時の条件。\n` +
    `const EMBEDDED_YAML = ${JSON.stringify(yaml)};\n` +
    parts.join('\n\n') +
    `\n})();\n`
  );
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  fs.writeFileSync(path.join(here, 'simulator.bundle.js'), buildBundle());
  console.log('simulator.bundle.js を作りました');
}
