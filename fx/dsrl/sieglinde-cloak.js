// 은신 망토: 두건 달린 망토가 휙 덮이며 몸을 가리고, 아래 자락부터 잎과 그림자로 흩어진다. 0.45초. 원점은 몸 가운데.
import { fit, ease, clamp, Rng, TAU, tileFbm } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde cloak", desc: "A hooded mantle sweeps shut over the body, then dissolves from its hem into shadow wisps and silver-green leaves drifting up.",
  tags: ["dsrl", "dragon", "vanish", "one-shot"], size: [112, 144], density: 2, origin: [56, 76], duration: 0.45, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#0a1412", "#14302a", "#2b6e58", "#8af0c8", "#e6fff6"], seed: 2 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.95) return;
  const g = ease.outCubic(clamp(k / 0.22)), out = clamp((k - 0.3) / 0.6);
  p.each(-27, -36, 27, 33, (x, y, sx, sy) => {
    const v = (y + 25) / 49; if (v < -0.02 || v > 1.12) return;                 // 0 두건 → 1 자락
    const hood = v < 0.27 ? 7.6 * Math.sqrt(clamp(1 - ((v - 0.17) / 0.19) ** 2)) : 0;
    const w = Math.max(hood, v > 0.2 ? 5.5 + 13 * (v - 0.2) ** 0.75 * (0.5 + 0.5 * g) : 0), X = x - 2.2 * Math.sin(v * 3 - k * 9) * v;
    const hem = 1.0 + 0.055 * Math.sin(X * 0.85 + k * 12); if (v > hem) return;
    const e = w - Math.abs(X); if (e < 0) return;
    const n = (0.5 + 0.5 * tileFbm(X / 13 + 5, y / 11 + k * 2, 1, 0, 6, 6)) * 0.7 + (1 - v) * 0.45 + 0.02; if (n < out * 1.2) return;
    const fold = Math.sin(X * (0.95 - v * 0.35) + Math.sin(v * 5) * 0.8), edge = e < 1 || v > hem - 0.03 || (out > 0 && n < out * 1.2 + 0.06);
    const face = v > 0.1 && v < 0.25 && Math.abs(X) < 3.6;
    p.blendPx(sx, sy, edge ? (out > 0.05 ? C[3] : C[2]) : face ? C[0] : fold > 0.55 ? C[2] : fold > -0.35 ? C[1] : C[0], 0.96);
  });
  for (let i = 0; i < 18; i++) {
    const s = clamp((k - R.range(0.15, 0.4)) / 0.55), x0 = R.range(-14, 14), y0 = R.range(-10, 22), z = R.range(2, 3.4) * (1 - s), q = s * 6 + i; if (s <= 0 || s >= 1) continue;
    const x = x0 + (x0 > 0 ? 1 : -1) * 10 * ease.outCubic(s), y = y0 - 14 * s;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[3] : C[4]);
  }
}
