// 불가사리의 달군 대검이 꽂힌 자리: 쇳물 기둥이 치솟고 달궈진 쇳조각 가시가 방사형으로 돋았다가 검게 식으며 부서진다. 바닥에는 쇳물 고리. 0.7초.
import { fit, clamp, ease, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari forge", desc: "A red-hot greatsword plunges: a column of molten iron leaps up, glowing iron spikes burst radially, cool to black and shatter; a molten ring rolls along the ground.",
  tags: ["dsrl", "dokkaebi", "molten", "impact", "one-shot"],
  size: [248, 216], density: 2, origin: [124, 140], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a060a", "#b01c1c", "#ff5a2a", "#ffb84a", "#fff4d0"], seed: 23 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.97) return;
  // 쇳물 고리: 납작하게 퍼진다
  const rr = 12 + 44 * ease.outCubic(k), th = 5.5 * (1 - k);
  p.each(-60, -30, 60, 30, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y / 0.45) - rr) / Math.max(th, 0.6);
    if (d <= 1) p.blendPx(sx, sy, d < 0.35 ? C[4] : d < 0.7 ? C[3] : C[2], (1 - d * 0.6) * (1 - k));
  });
  // 가시: 달궈져 솟고, 식어 검어지며 부서진다
  const g = ease.outCubic(clamp(k / 0.16)), br = clamp((k - 0.42) / 0.5);
  for (let i = 0; i < 13; i++) {
    const a = Math.PI + (i / 12) * Math.PI + R.range(-0.09, 0.09), len = R.range(20, 40), w = R.range(3, 5) * (1 - br), ca = Math.cos(a), sa = Math.sin(a) * 0.85;
    const L = len * g, r0 = 4 + br * (len - 4), cool = clamp((k - 0.2) / 0.3);
    if (br < 1 && L > r0) {
      p.poly([[ca * r0 - sa * w, sa * r0 + ca * w], [ca * L, sa * L], [ca * r0, sa * r0]], cool > 0.6 ? C[1] : C[3]);
      p.poly([[ca * r0 + sa * w, sa * r0 - ca * w], [ca * L, sa * L], [ca * r0, sa * r0]], cool > 0.6 ? C[0] : C[2]);
      p.line(ca * r0, sa * r0, ca * L, sa * L, cool > 0.6 ? C[2] : WHITE);
    }
    if (br > 0) for (let j = 0; j < 2; j++) {
      const d = len * (0.55 + 0.4 * j) + br * 12, x = ca * d, y = sa * d + br * br * 16, s = 2.1 * (1 - br);
      if (s > 0.4) p.poly([[x - s, y], [x, y - s * 1.5], [x + s, y], [x, y + s]], j ? C[2] : C[1]);
    }
  }
  // 쇳물 기둥과 튀는 방울
  const col = 1 - clamp(k / 0.45);
  if (col > 0) p.each(-14, -60, 14, 4, (x, y, sx, sy) => {
    const h = -y / (56 * ease.outCubic(clamp(k / 0.18))), w = (10 * (1 - h) + 2.5) * col;
    if (h < 0 || h > 1) return;
    const e = Math.abs(x + Math.sin(y * 0.3 + t * 40) * 1.4) / w;
    if (e <= 1) p.blendPx(sx, sy, e < 0.4 ? WHITE : e < 0.7 ? C[4] : C[3], (1 - h * 0.5) * (1.1 - e * 0.5) * Math.min(1, col * 2));
  });
  for (let i = 0; i < 24; i++) {
    const a = -Math.PI / 2 + R.range(-1.2, 1.2), v = R.range(40, 92), s = clamp(k / R.range(0.6, 0.95));
    if (s >= 1) continue;
    const x = Math.cos(a) * v * s * 0.8, y = Math.sin(a) * v * s + 70 * s * s, z = 1.9 * (1 - s * 0.6);
    p.disc(x, y, z, s < 0.4 ? C[4] : s < 0.7 ? C[3] : C[2], 1);
  }
  const f = 1 - clamp(k / 0.2);
  if (f > 0) { p.disc(0, 0, 15 * f + 3, C[3], 0.6 * f); p.disc(0, 0, 9 * f + 2, WHITE, f); }
}
