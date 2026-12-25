// 노엘의 유성이 떨어진 자리: 흰 섬광과 함께 금빛 별꼴 빛살이 터지고, 충격파 고리가 퍼지며,
// 금빛·하늘빛 별 조각이 튀고 보랏빛 먼지가 피어오른다. 0.6초.
import { fit, ease, Rng, clamp, WHITE, star } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TR = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => { const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, a); });
const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL noel meteor impact", desc: "A falling star lands: a white flash, gold star-shaped rays, a shockwave ring, gold and sky-blue star bits flying, violet dust rising.",
  tags: ["dsrl", "impact", "explosion", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a2a9a", "#ff8a3a", "#ffc83a", "#fff0a0", "#7ae0ff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (k < 0.12) { p.disc(0, 0, 7 - k * 20, WHITE, 1); p.disc(0, 0, 10, C[3], 0.5); }
  // 별꼴 빛살 다섯
  const g = clamp(k / 0.4);
  if (g < 1) { const L = 6 + 16 * ease.outCubic(g); const pts = star(0, 0, 2, L, 5, -Math.PI / 2); for (let i = 0; i < 5; i++) TL(p, 0, 0, pts[i * 2][0], pts[i * 2][1], g < 0.3 ? WHITE : C[3], 1 - g); }
  const q = clamp(k / 0.5);
  if (q < 1) { const rr = 5 + 22 * ease.outCubic(q); TR(p, 0, 0, rr, 2 * (1 - q) + 0.5, C[2], 0.9 * (1 - q)); TR(p, 0, 0, rr - 2, 1, C[4], 0.5 * (1 - q)); }
  // 먼지
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), u = clamp((k - 0.1) / 0.8); if (u <= 0 || u >= 1) continue;
    const d = 5 + 10 * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.7 - 8 * u;
    p.disc(x, y, 2 + 3 * u, C[0], 0.4 * (1 - u));
  }
  // 별 조각
  for (let i = 0; i < 10; i++) {
    const a = R.range(0, 6.28), v = R.range(14, 26), life = R.range(0.4, 0.8), u = clamp(k / life); if (u >= 1) continue;
    const d = 3 + v * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 8 * u * u, c = i % 2 ? C[4] : C[2];
    p.blend(x, y, u < 0.25 ? WHITE : c, 1 - u);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + dx, y + dy, c, 0.6 * (1 - u));
  }
}
