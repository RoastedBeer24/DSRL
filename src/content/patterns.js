// 탄막 패턴 도구. 세계 파일의 적·보스가 이것들을 조합해 쓴다.
// g는 런(src/game/run.js), e는 탄을 쏘는 적이다.
import { TAU } from '../engine/util.js';

export const DOWN = Math.PI / 2;
/** 적에서 플레이어를 향하는 각도. */
export const aim = (g, e) => Math.atan2(g.p.y - e.y, g.p.x - e.x);
/** 주기 타이머: iv초마다 한 번 true. 이름(k)을 달리하면 적 하나가 여러 주기를 독립적으로 돌린다. */
export function tick(g, e, k, iv) {
  e.cd[k] = (e.cd[k] ?? iv * 0.6) - g.dt;
  if (e.cd[k] > 0) return false;
  e.cd[k] += iv;
  return true;
}
/** a 방향을 중심으로 spread 폭에 n발. */
export function fan(g, e, a, n, spread, sp, kind, o) {
  for (let i = 0; i < n; i++) g.shoot(e.x, e.y, a + (n > 1 ? (i / (n - 1) - 0.5) * spread : 0), sp, kind, o);
}
/** 전방위 n발. off는 시작 각도. */
export function ring(g, e, n, sp, off, kind, o) {
  for (let i = 0; i < n; i++) g.shoot(e.x, e.y, off + (i / n) * TAU, sp, kind, o);
}
/** 화면 위쪽 무작위 위치에서 아래로 떨어지는 탄. */
export function rain(g, sp, kind) { g.shoot(10 + g.rng() * (g.W - 20), -4, DOWN, sp, kind); }
