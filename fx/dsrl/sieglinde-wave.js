// 검기 물결: 벤 자리에서 앞(+x)으로 날아가는 초승달. 반복. 폭 약 40.
import { fit, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde wave", desc: "A thin crescent sword-wave flying right, silver leading edge, green wind peeling off its back.",
  tags: ["dsrl", "dragon", "projectile", "loop"], size: [60, 104], density: 2, origin: [40, 52], duration: 0.3, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#0c3028", "#1f9a70", "#6af0ba", "#dcfff2", "#ffffff"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-20, -25, 9, 25, (x, y, sx, sy) => {
    const v = y / 23; if (Math.abs(v) >= 1) return;
    const fx = 6 - 14 * v * v, th = 9.5 * (1 - v * v) ** 0.7, e = fx - x;
    if (e < 0) { if (e > -2) p.blendPx(sx, sy, C[2], (1 + e / 2) * 0.5); return; }
    if (e < th * 0.2) p.blendPx(sx, sy, C[4], 1);
    else if (e < th * 0.45) p.blendPx(sx, sy, C[3], 0.95);
    else if (e < th) p.blendPx(sx, sy, C[2], 0.8 * (1 - (e / th - 0.45)));
    else { const q = (e - th) / 9, w = Math.sin(y * 0.9 + k * TAU + x * 0.2); if (q < 1 && w > 0.35 + q * 0.4) p.blendPx(sx, sy, C[1], (1 - q) * 0.7); }
  });
}
