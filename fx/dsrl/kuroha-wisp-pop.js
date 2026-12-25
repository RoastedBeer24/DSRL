// 쿠로하의 여우불이 터질 때: 여우불이 한 번 움츠렸다가 진홍빛 불덩이로 확 부풀어 터지고, 불꽃 혀가 사방으로 튀며,
// 보랏빛 화염 고리가 퍼지고, 검은 그을음 연기가 피어올라 흩어진다. 0.6초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TA = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, a);
});

export const meta = {
  name: "DSRL kuroha wisp pop", desc: "A foxfire bursts: it shrinks, then swells into a crimson fireball and pops, tongues of flame fly out, a violet fire ring spreads and black soot rises and drifts away.",
  tags: ["dsrl", "fire", "explosion", "one-shot"],
  size: [160, 160], density: 2, origin: [80, 84], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#140818", "#6a1aa0", "#c02a6a", "#ff4a6a", "#ffb0c8"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 불덩이
  const s = clamp(k / 0.3), r = 4 + 12 * ease.outExpo(s);
  if (s < 1) {
    p.disc(0, 0, r + 2, C[1], 0.5 * (1 - s));
    p.disc(0, 0, r, C[2], 0.9 * (1 - s));
    p.disc(0, -r * 0.15, r * 0.72, C[3], 1 - s);
    p.disc(0, -r * 0.2, r * 0.45, s < 0.35 ? WHITE : C[4], 1 - s);
  }
  // 화염 고리
  const q = clamp((k - 0.05) / 0.6), rr = 6 + 24 * ease.outCubic(q);
  if (q > 0 && q < 1) { TA(p, 0, 0, rr, 2.4 * (1 - q) + 0.6, C[1], 0.8 * (1 - q)); TA(p, 0, 0, rr - 0.5, 1, C[3], 0.9 * (1 - q)); }
  // 불꽃 혀
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * 6.28 + R.range(-0.2, 0.2), v = R.range(18, 30), life = R.range(0.4, 0.7);
    const u = clamp(k / life); if (u >= 1) continue;
    const d = 4 + v * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d - 6 * u;
    const len = 5 * (1 - u) + 1;
    for (let j = 0; j <= len; j += 0.5) p.blend(x - Math.cos(a) * j, y - Math.sin(a) * j, j < 1 ? (u < 0.3 ? WHITE : C[4]) : j < 3 ? C[3] : C[2], (1 - u) * (1 - j / (len + 1)));
  }
  // 그을음 연기
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), st = R.range(0.1, 0.3), life = R.range(0.5, 0.7), u = clamp((k - st) / life);
    if (u <= 0 || u >= 1) continue;
    const d = 6 + 12 * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.7 - 12 * u;
    p.disc(x, y, 2.5 + 3 * u, C[0], 0.7 * (1 - u));
    p.disc(x - 1, y - 1, 1.2 + 1.5 * u, C[1], 0.35 * (1 - u));
  }
}
