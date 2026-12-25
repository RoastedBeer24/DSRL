// 뇌수 수인: 낙뢰가 떨어지는 순간. 기준점(0, 0)은 번개가 꽂히는 자리, 위로 130px 위에서 내리친다.
// 지그재그 번개 줄기(흰 심지 + 노란 테)와 곁가지가 두세 번 깜빡이며 모양을 바꾸고, 꽂힌 자리에 하얀 섬광과
// 퍼지는 고리, 위로 튀었다 떨어지는 불꽃, 바닥을 기는 짧은 전기 갈래가 남는다. 0.5초. 무작위는 시드로만.
import { fit, ease, WHITE, Rng, bolt, forks } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 번개 줄기 하나: 두꺼운 테(옅게) 위에 1px 심지
const zap = (p, pts, core, rim, a) => {
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1], [x1, y1] = pts[i], n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
    for (let j = 0; j <= n; j++) {
      const x = x0 + (x1 - x0) * j / n, y = y0 + (y1 - y0) * j / n;
      p.blend(x - 1, y, rim, 0.55 * a);
      p.blend(x + 1, y, rim, 0.55 * a);
    }
  }
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1], [x1, y1] = pts[i], n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
    for (let j = 0; j <= n; j++) p.blend(x0 + (x1 - x0) * j / n, y0 + (y1 - y0) * j / n, core, a);
  }
};

export const meta = {
  name: "DSRL youkai thunder", desc: "A lightning strike from 130 px above: a forked white-cored bolt flickers, then a white flash, a ring, sparks thrown up and short arcs on the ground.",
  tags: ["dsrl", "lightning", "one-shot"],
  size: [112, 328], density: 2, origin: [56, 280], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a04", "#8a6a10", "#ffe04a", "#fff6b0", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  // 번개 줄기: 0.2초 동안, 두 프레임마다 모양이 바뀌고 밝기가 출렁인다
  if (t < 0.2) {
    const fr = Math.floor(t * 15);                              // 바뀌는 순서
    const R = new Rng(o.seed * 31 + fr);
    const top = -132, x0 = R.range(-8, 8);
    const pts = bolt(R, x0, top, 0, 0, { jag: 0.18, depth: 5 });
    const br = forks(R, pts, { count: 3, len: 22, jag: 0.35, spread: 0.8 });
    const a = fr % 2 ? 0.7 : 1;
    for (const b of br) zap(p, b, C[3], C[2], 0.6 * a);
    zap(p, pts, WHITE, C[2], a);
  }
  const R = new Rng(o.seed);
  // 꽂힌 자리: 섬광
  if (t < 0.09) {
    const f = 1 - t / 0.09;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95);
    p.disc(0, 0, 8 + 3 * f, C[3], 0.4 * f);
  }
  // 고리
  const u = Math.min(1, t / 0.32);
  if (u < 1) sring(p, 3 + 16 * ease.outExpo(u), u < 0.25 ? 1.5 : 1.0, u < 0.2 ? WHITE : C[3], 0.9 * (1 - u));
  // 불꽃: 위로 튀었다가 떨어진다. 속도만큼 늘어난 두 색 줄
  for (let i = 0; i < 12; i++) {
    const a = -Math.PI / 2 + R.range(-1.3, 1.3), v = R.range(50, 110), life = R.range(0.22, 0.42);
    if (t >= life) continue;
    const s = t / life, g = 420;
    const x = Math.cos(a) * v * t, y = Math.sin(a) * v * t + 0.5 * g * t * t;
    const vx = Math.cos(a) * v, vy = Math.sin(a) * v + g * t, vl = Math.hypot(vx, vy) || 1;
    if (y > 4) continue;
    p.blend(x, y, s < 0.4 ? WHITE : C[3], 1 - s * 0.7);
    p.blend(x - vx / vl * 1.5, y - vy / vl * 1.5, C[2], 0.8 * (1 - s));
    p.blend(x - vx / vl * 3, y - vy / vl * 3, C[1], 0.5 * (1 - s));
  }
  // 바닥을 기는 짧은 전기 갈래: 0.08 ~ 0.35초, 두 프레임마다 모양이 바뀐다
  if (t > 0.06 && t < 0.36) {
    const fr = Math.floor(t * 15), Q = new Rng(o.seed * 7 + fr);
    const a0 = 1 - (t - 0.06) / 0.3;
    for (let i = 0; i < 3; i++) {
      const ang = (i / 3) * Math.PI * 2 + Q.range(-0.5, 0.5), L = Q.range(9, 16);
      const pts = bolt(Q, Math.cos(ang) * 3, Math.sin(ang) * 3, Math.cos(ang) * L, Math.sin(ang) * L, { jag: 0.3, depth: 3 });
      for (let j = 1; j < pts.length; j++) {
        const [x0, y0] = pts[j - 1], [x1, y1] = pts[j], n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
        for (let m = 0; m <= n; m++) p.blend(x0 + (x1 - x0) * m / n, y0 + (y1 - y0) * m / n, fr % 2 ? C[3] : WHITE, a0);
      }
    }
  }
}
