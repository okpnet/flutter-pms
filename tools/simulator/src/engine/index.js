// エンジンの入口(バレル)。ブラウザと Node の両方で使う。
import { makeConfig } from './config.js';
import { buildWorld } from './world.js';
import { Sim } from './factory.js';

export { makeConfig, buildWorld, Sim };
export { TYPE_LABELS, center } from './layout.js';

/** 条件から、上下 2 つの工場を作る(同じ世界)。 */
export function createPair(input) {
  const cfg = makeConfig(input);
  const world = buildWorld(cfg);
  return { cfg, world, paper: new Sim(cfg, world, 'paper'), app: new Sim(cfg, world, 'app') };
}
