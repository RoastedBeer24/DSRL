// FA-00(플레이어) 큰 폭발: 중탄두 미사일·드론 자폭. 흰 섬광 두 프레임 → 청록 불덩이가 부풀며 식고,
// 고리 두 겹(빠른 흰 고리, 느린 청록 고리)이 퍼지며, 길게 늘어진 불티와 짙은 청록 연기 덩어리가 감속하며 옅어진다.
// 반지름 18 안팎. 연기는 진짜 알파의 매끈한 원(망점 없음), 위가 밝다.
import { fit, ease, WHITE, Rng, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL fa00p blast", desc: "A heavy cyan detonation: two white frames, a swelling fireball that cools, a fast white ring and a slow cyan ring, long sparks and soft dark-teal smoke.",
  tags: ["dsrl", "impact", "explosion", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 9 },
};

const SMOKE = hex("#16343c"), SMOKE_L = hex("#2c5660");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 연기: 뒤에 깔린다
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(5, 10), r0 = R.range(3, 5), st = R.range(0.1, 0.2);
    if (t < st) continue;
    const s = (t - st) / (D - st);
    if (s >= 1) continue;
    const d = v * ease.outQuart(Math.min(1, s * 1.6)), x = Math.cos(a) * d, y = Math.sin(a) * d - 3 * s;
    const r = r0 * (1 + 0.6 * s), al = 0.55 * (1 - s) * (1 - s);
    p.disc(x, y, r, SMOKE, al);
    p.disc(x - 0.6, y - 0.8, r * 0.6, SMOKE_L, al * 0.7);
  }
  // 불덩이: 빠르게 부풀었다가 식으며 오그라든다. 왼쪽 위와 가운데가 밝다
  if (t < 0.3) {
    const u = t / 0.3, r = (3 + 6 * ease.outCubic(Math.min(1, u * 2))) * (u < 0.5 ? 1 : 1 - (u - 0.5) * 0.9), hole = 0;
    p.each(-r - 1, -r - 1, r + 1, r + 1, (x, y, sx, sy) => {
      const d = Math.hypot(x, y);
      if (d > r || d < hole) return;
      const lit = (-(x + y) / (r * 1.5)) + (1 - d / r) * 0.8 - u * 0.9;   // 위·왼쪽, 가운데가 뜨겁다
      const c = lit > 0.55 ? WHITE : lit > 0.2 ? C[3] : lit > -0.25 ? C[2] : C[1];
      p.blendPx(sx, sy, c, Math.min(1, (1.1 - u * 0.85) - (d > r - 1 ? 0.35 : 0)));
    });
  }
  if (t < 0.067) p.disc(0, 0, 10, WHITE, 0.85);
  // 고리 두 겹
  const u1 = Math.min(1, t / 0.2);
  if (u1 < 1) sring(p, 4 + 14 * ease.outExpo(u1), 1.4, WHITE, 1 - u1);
  const u2 = Math.min(1, t / 0.45);
  if (u2 < 1) sring(p, 3 + 16 * ease.outCubic(u2), u2 < 0.4 ? 1.6 : 1.1, C[2], 0.9 * (1 - u2));
  // 불티: 길게 늘어졌다가 줄어든다
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + R.range(-0.3, 0.3), v = R.range(12, 19), life = R.range(0.45, 0.85);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), tail = 4 * (1 - s) + 0.5, cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= tail; j++) p.blend(cx * (d - j), cy * (d - j) + 2 * s * s, j === 0 ? (s < 0.4 ? WHITE : C[3]) : C[2], (1 - s) * (1 - j / (tail + 1)));
  }
}
