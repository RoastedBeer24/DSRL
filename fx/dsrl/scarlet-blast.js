// 스칼렛: 포탄 작렬 (0.9초, 원점이 터진 자리). 앵무새가 짚은 자리에 떨어진 포탄·터지는 화약통.
// 흰 섬광 → 진홍 불덩이 무리가 부풀었다 식어 검붉은 연기로, 청록 유령불 충격 고리가 번지고, 불티와 나뭇조각이 튀어 떨어진다.
// 색: palette(불), ghost(유령불·고리)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export const meta = {
  name: "DSRL scarlet blast", desc: "A cannonball blast: white flash, crimson fireballs swelling and cooling into dark smoke, a teal ghost-fire shock ring, sparks and wood splinters flying.",
  tags: ["dsrl", "pirate", "explosion", "one-shot"],
  size: [160, 160], density: 2, origin: [80, 80], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0810", "#8a1424", "#ff4050", "#ffa060", "#fff0c8"],
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
    wood: ["#2a1018", "#5a2a20"], seed: 4,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const F = fit(o.palette, 5), G = fit(o.ghost, 5), Wd = o.wood.map ? fit(o.wood, 2) : [0, 0], D = meta.duration;
  if (t >= D - 0.01) return;
  // 충격 고리 (청록 유령불)
  {
    const k = clamp(t / 0.45);
    if (k < 1) {
      const r = 6 + 28 * ease.outCubic(k);
      p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
        const d = Math.abs(Math.hypot(x, y) - r);
        if (d < 1.6) p.blendPx(sx, sy, d < 0.6 && k < 0.5 ? WHITE : G[3], (1 - d / 1.6) * (1 - k));
        else if (d < 3 && Math.hypot(x, y) < r) p.blendPx(sx, sy, G[2], 0.25 * (1 - k));
      });
    }
  }
  // 연기: 불덩이가 식은 자리에서 부풀며 오른다
  for (let i = 0; i < 9; i++) {
    const R = rng(o.seed, i), st = R.range(0.12, 0.3), life = R.range(0.45, 0.6);
    const k = (t - st) / life;
    if (k <= 0 || k >= 1) continue;
    const a = R.range(0, Math.PI * 2), d = R.range(3, 13) * ease.outCubic(k);
    const x = Math.cos(a) * d, y = Math.sin(a) * d - 10 * k;
    const r = 3 + 5 * ease.outQuad(k);
    p.disc(x, y, r, F[0], 0.55 * (1 - k));
    p.disc(x - 0.5, y - 1, r * 0.6, G[1], 0.3 * (1 - k));
  }
  // 불덩이
  for (let i = 0; i < 9; i++) {
    const R = rng(o.seed + 3, i), st = R.range(0, 0.06), life = R.range(0.25, 0.42);
    const k = (t - st) / life;
    if (k <= 0 || k >= 1) continue;
    const a = R.range(0, Math.PI * 2), d = R.range(2, 11) * ease.outCubic(k);
    const x = Math.cos(a) * d, y = Math.sin(a) * d - 4 * k;
    const r = (3 + R.range(0, 3)) * (0.6 + 0.6 * ease.outQuad(Math.min(1, k * 2))) * (1 - 0.4 * k);
    p.disc(x, y, r, k < 0.3 ? F[3] : k < 0.65 ? F[2] : F[1], 0.95 * (1 - k * k));
    if (k < 0.6) p.disc(x - 0.6, y - 0.6, r * 0.6, k < 0.25 ? WHITE : k < 0.45 ? F[4] : F[3], 0.9 * (1 - k));
    p.light(x, y, F[3], 0.3 * (1 - k));
  }
  // 섬광
  if (t < 0.08) { const k = 1 - t / 0.08; p.disc(0, 0, 11 * k + 3, WHITE, 0.95 * k); }
  // 불티 (중력)
  for (let i = 0; i < 12; i++) {
    const R = rng(o.seed + 7, i), life = R.range(0.35, 0.6), k = t / life;
    if (k >= 1) continue;
    const a = R.range(0, Math.PI * 2), sp = R.range(50, 95);
    const x = Math.cos(a) * sp * t, y = Math.sin(a) * sp * t + 90 * t * t;
    const vx = Math.cos(a) * sp, vy = Math.sin(a) * sp + 180 * t, vl = Math.hypot(vx, vy) || 1;
    lineB(p, x - vx / vl * 3, y - vy / vl * 3, x, y, (u) => (u > 0.5 ? WHITE : F[3]), (u) => u * (1 - k));
  }
  // 나뭇조각 (돌며 떨어진다)
  for (let i = 0; i < 6; i++) {
    const R = rng(o.seed + 11, i), life = R.range(0.55, 0.85), k = t / life;
    if (k >= 1) continue;
    const a = -Math.PI / 2 + R.range(-1.3, 1.3), sp = R.range(45, 70);
    const x = Math.cos(a) * sp * t, y = Math.sin(a) * sp * t + 140 * t * t;
    const ang = R.range(0, 6) + t * R.range(8, 16), L = R.range(1.5, 2.5);
    lineB(p, x - Math.cos(ang) * L, y - Math.sin(ang) * L, x + Math.cos(ang) * L, y + Math.sin(ang) * L, Wd[1], k < 0.7 ? 1 : (1 - k) / 0.3);
  }
}
