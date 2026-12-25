// 노엘의 물약병이 깨질 때: 하얀 섬광, 유리 조각이 빙글 돌며 튀어 떨어지고, 물약이 왕관처럼 사방으로 튀며,
// 물약 색 연기가 둥글게 피어오르고 거품 몇 개가 떠올라 톡 꺼진다. 색은 팔레트(어두운 → 밝은)로, 물약 종류마다 변형. 0.6초.
import { fit, ease, Rng, clamp, WHITE, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };
const TR = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => { const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, a); });

export const meta = {
  name: "DSRL noel shatter", desc: "A potion bottle shatters: a white flash, spinning glass slivers that fall, a crown splash of potion, a puff of potion-coloured smoke and a few bubbles that pop.",
  tags: ["dsrl", "arcane", "liquid", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 60], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a0a3a", "#c02a8a", "#ff6ac8", "#ffc0ec"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) { const f = 1 - t / 0.07; p.disc(0, 0, 3 + 3 * f, WHITE, 1); p.disc(0, 0, 8, C[3], 0.5 * f); }
  // 연기
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * 6.28 + R.range(-0.3, 0.3), st = R.range(0, 0.1), u = clamp((k - st) / 0.8);
    if (u <= 0 || u >= 1) continue;
    const d = 3 + 10 * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.8 - 6 * u;
    p.disc(x, y, 2 + 3 * u, C[1], 0.28 * (1 - u));
    p.disc(x - 1, y - 1, 1 + 1.6 * u, C[2], 0.22 * (1 - u));
  }
  // 고리
  const q = clamp(k / 0.35); if (q < 1) TR(p, 0, 0, 4 + 14 * ease.outCubic(q), 1.5 * (1 - q) + 0.5, C[2], 0.8 * (1 - q));
  // 물보라 왕관
  for (let i = 0; i < 14; i++) {
    const a = (i / 14) * 6.28 + R.range(-0.2, 0.2), v = R.range(14, 22), life = R.range(0.4, 0.65);
    const s = clamp(k / life); if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), len = 5 * (1 - s) + 1, cx = Math.cos(a), cy = Math.sin(a), g = 10 * s * s;
    for (let j = 0; j <= len; j += 0.5) p.blend(cx * (d - j), cy * (d - j) + g, j < 1 ? (s < 0.3 ? WHITE : C[3]) : C[2], (1 - s) * (1 - j / (len + 1)));
    p.disc(cx * d, cy * d + g, 0.9, C[2], 1 - s);
  }
  // 유리 조각
  for (let i = 0; i < 9; i++) {
    const a = R.range(0, 6.28), v = R.range(60, 100), life = R.range(0.35, 0.6), spin = R.range(-22, 22), len = R.range(1.5, 2.8);
    if (t >= life) continue;
    const s = t / life, f = (1 - Math.exp(-4 * t)) / 4;
    const x = Math.cos(a) * v * f, y = Math.sin(a) * v * f + 70 * t * t, r = a + spin * t;
    const glint = Math.cos(r * 2) > 0.3;
    TL(p, x - Math.cos(r) * len, y - Math.sin(r) * len, x + Math.cos(r) * len, y + Math.sin(r) * len, glint ? WHITE : hex("#c8e8ff"), (1 - s) * (glint ? 1 : 0.75));
  }
  // 거품
  for (let i = 0; i < 5; i++) {
    const x0 = R.range(-8, 8), st = R.range(0.1, 0.3), life = R.range(0.35, 0.5), rr = R.range(1.2, 2), s = (k - st) / life;
    if (s <= 0 || s >= 1) continue;
    const x = x0 + Math.sin(s * 9 + i) * 1.3, y = R.range(-2, 3) - 16 * ease.outCubic(s);
    if (s > 0.85) { p.blend(x - rr - 1, y, C[3], 0.8); p.blend(x + rr + 1, y, C[3], 0.8); continue; }
    TR(p, x, y, rr + 0.5, 0.9, C[3], 0.9); p.blend(x - 0.6, y - 0.6, WHITE, 0.9);
  }
}
