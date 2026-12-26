// 용혈이 막은 순간: 비늘 고리가 깨지며 붉은 비늘 조각과 핏빛 파문이 퍼진다. 0.5초.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde guard", desc: "The scale ring takes the hit: a crimson shock ring, scale shards tumble outward.",
  tags: ["dsrl", "dragon", "ward", "impact", "one-shot"], size: [176, 176], density: 2, origin: [88, 88], duration: 0.5, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#24060c", "#8a1424", "#e8343e", "#ff9a70", "#fff0d8"], seed: 4 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.95) return;
  const R1 = 20 + 20 * ease.outCubic(k), w = 5 * (1 - k) ** 1.4;
  p.each(-43, -43, 43, 43, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y) - R1);
    if (d < w) p.blendPx(sx, sy, d < w * 0.35 ? C[4] : d < w * 0.7 ? C[3] : C[2], 1); else if (d < w + 4) p.blendPx(sx, sy, C[2], (1 - (d - w) / 4) * 0.4 * (1 - k));
  });
  if (k < 0.2) p.disc(0, 0, 22 * (1 - k * 3), C[3], 0.6);
  for (let i = 0; i < 18; i++) {
    const a = (i / 18) * TAU + R.range(-0.15, 0.15), d = 20 + R.range(10, 22) * ease.outCubic(k), z = R.range(3, 4.6) * (1 - k) ** 0.7, q = a + k * R.range(-6, 6), x = Math.cos(a) * d, y = Math.sin(a) * d + 8 * k * k;
    const P = (u, v) => [x + Math.cos(q) * u * z - Math.sin(q) * v * z, y + Math.sin(q) * u * z + Math.cos(q) * v * z];
    p.poly([P(1.1, 0), P(0.4, 0.75), P(-0.8, 0.6), P(-0.8, -0.6), P(0.4, -0.75)], C[1]);
    p.poly([P(0.7, 0), P(0.2, 0.4), P(-0.5, 0.3), P(-0.5, -0.3), P(0.2, -0.4)], i % 2 ? C[2] : C[3]);
  }
}
