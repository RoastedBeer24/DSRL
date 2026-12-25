// 시오리 혼불이 맞을 때(한 번): 흰 섬광 → 푸른 고리가 퍼지고, 혼 부스러기 대여섯이 위로 흔들리며 흩어진다. 0.3초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori wisp pop", desc: "A soul wisp bursting on impact: a white flash, a thin blue ring spreading out, five soul flecks wavering upward and fading.",
  tags: ["dsrl", "ghost", "impact", "soul", "one-shot"],
  size: [48, 56], density: 2, origin: [24, 32], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t / D >= 0.97) return;
  const R = new Rng(o.seed);
  const f = 1 - clamp(t / 0.07);
  if (f > 0) p.disc(0, 0, 1.5 + 2.5 * f, WHITE, f);
  const u = clamp(t / 0.22);
  if (u < 1) {
    const r = 2 + 7 * ease.outCubic(u), w = 1.4 * (1 - u) + 0.5;
    p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - r);
      if (d < w) p.blendPx(sx, sy, u < 0.25 ? C[3] : C[2], (1 - u) * (1 - d / w));
    });
  }
  for (let i = 0; i < 6; i++) {
    const a = -Math.PI / 2 + R.range(-1.6, 1.6), v = R.range(5, 10), ph = R.range(0, 6), st = R.range(0, 0.05);
    const s = clamp((t - st) / 0.24);
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outQuad(s), x = Math.cos(a) * d + Math.sin(ph + s * 9) * 1.2, y = Math.sin(a) * d - 3 * s;
    p.blend(x, y, s < 0.35 ? WHITE : C[3], 1 - s);
    p.blend(x, y + 1, C[2], 0.6 * (1 - s));
  }
}
