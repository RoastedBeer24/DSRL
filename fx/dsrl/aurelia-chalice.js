// 아우렐리아: 보석 잔 (0.85초, 원점이 잔의 몸통 가운데). 루비가 박힌 금 잔이 빛나며 나타나 오른쪽으로 기울고,
// 잔 입에서 루비·에메랄드 알이 반짝이며 쏟아져 떨어지다 사라진다. 잔은 다시 서며 반짝임과 함께 사라진다.
// 색: palette(금, 어두운 → 밝은), gem(루비 어두운·밝은, 에메랄드 어두운·밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";

export const meta = {
  name: "DSRL aurelia jeweled chalice", desc: "A golden chalice set with a ruby fades in with a gleam, tips to the right and pours a stream of glittering ruby and emerald beads that fall away, then rights itself and vanishes in a sparkle.",
  tags: ["dsrl", "gold", "prop", "one-shot"],
  size: [44, 50], origin: [16, 18], duration: 0.85, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#4a2a04", "#8a5a0c", "#d09a1c", "#ffd24a", "#fff4c0"],
    gem: ["#7a0a1e", "#ff4a6a", "#0a6a3a", "#4aff9a"], seed: 4,
  },
};

// 잔의 반폭 (y: -9 입 ~ +10 받침, 몸통 가운데 0)
function halfw(y) {
  if (y < -9 || y > 10) return -1;
  if (y <= 1) return 6.0 - 3.6 * ((y + 9) / 10) ** 2 * 0.4 - ((y + 9) / 10) * 1.6;   // 잔 몸통 (입이 넓다)
  if (y <= 7) return 1.0;                                                            // 대
  return 1.0 + (y - 7) * 1.4;                                                        // 받침
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), G = fit(o.gem, 4), D = meta.duration;
  if (t >= D - 0.01) return;
  const inA = ease.outCubic(clamp(t / 0.12)), outA = 1 - clamp((t - 0.68) / 0.15);
  const tilt = ease.inOutQuad ? ease.inOutQuad(clamp((t - 0.08) / 0.22)) * (1 - ease.inOutQuad(clamp((t - 0.55) / 0.15))) : 0;
  const ang = tilt * 1.15;                     // 오른쪽으로 기운다 (라디안)
  const cs = Math.cos(ang), sn = Math.sin(ang);
  const A = inA * outA;
  // 잔 (기운 좌표로 그린다)
  for (let y = -10; y <= 11; y++) for (let x = -8; x <= 8; x++) {
    // 화면 점 (x, y) 를 잔 좌표로
    const u = x * cs + y * sn, v = -x * sn + y * cs;
    const hw = halfw(Math.round(v));
    if (hw < 0 || Math.abs(u) > hw + 0.5) continue;
    let c = u < -hw * 0.3 ? C[4] : u < hw * 0.35 ? C[3] : C[2];
    if (Math.abs(u) > hw - 0.6) c = C[1];
    if (Math.round(v) === -9) c = C[4];                      // 입 테
    if (v > 1.5 && v < 3) c = C[1];                          // 몸통 아래 띠
    if (Math.abs(u) < 1.6 && Math.abs(v + 3.5) < 1.6) c = (u < 0 && v < -3.5) ? G[1] : G[0] === c ? G[1] : (Math.abs(u) + Math.abs(v + 3.5) < 1.2 ? G[1] : G[0]);   // 루비
    p.blend(x, y, c, A);
  }
  p.light(-2, -5, C[4], 0.35 * A);
  // 잔 입 (오른쪽 위 모서리)에서 쏟아지는 보석 알
  const mx = 6 * cs + 9 * sn, my = -6 * sn * 0 + (6 * sn - 9 * cs);
  for (let i = 0; i < 16; i++) {
    const R = rng(o.seed, i);
    const st = 0.2 + i * 0.022 + R.range(0, 0.02);
    if (t < st || tilt < 0.4) { if (t < st) continue; }
    const tt = t - st;
    const vx = R.range(14, 30), vy = R.range(-10, 4);
    const x = mx + vx * tt, y = my + vy * tt + 120 * tt * tt;
    const al = 1 - clamp((tt - 0.3) / 0.2);
    if (al <= 0) continue;
    const g = (i % 2) * 2;
    const tw = Math.sin(tt * 50 + i * 1.7) > 0.5;
    p.blend(x, y, tw ? WHITE : G[g + 1], al);
    p.blend(x + 1, y, G[g], al); p.blend(x, y + 1, G[g], al); p.blend(x + 1, y + 1, G[g], al * 0.7);
    p.light(x, y, G[g + 1], 0.25 * al);
  }
  // 나타날 때·사라질 때 반짝임
  const gl = Math.max(clamp(1 - t / 0.12), clamp(1 - Math.abs(t - 0.74) / 0.08));
  if (gl > 0) {
    for (let d = -6; d <= 6; d++) {
      const a = gl * (1 - Math.abs(d) / 7);
      p.blend(-4 + d, -8, WHITE, a); p.blend(-4, -8 + d, WHITE, a);
    }
  }
}
