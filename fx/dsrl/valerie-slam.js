// 발레리(황실 근위대장): 증기 해머가 바닥을 친다. 하얀 섬광 뒤에 납작한 충격 고리가 두 겹 퍼지고, 놋쇠 불티와 돌 조각이 튀며
// 증기 덩이가 양옆으로 밀려난다. 0.6초.
import { fit, clamp, Rng, WHITE, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL valerie slam", desc: "A steam hammer hits the ground: white flash, two flat shock rings, brass sparks and rock chips, steam rolling outward.",
  tags: ["dsrl", "clockwork", "impact", "one-shot"],
  size: [224, 160], density: 2, origin: [112, 96], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1010", "#c8323a", "#ff9a3a", "#ffd88a", "#fff6e0"], steam: "#f4e8d8", seed: 5 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, S = hex(o.steam);
  if (k >= 0.98) return;
  const R = new Rng(o.seed), out = 1 - (1 - k) * (1 - k);
  for (let i = 0; i < 14; i++) {
    const s = i % 2 ? 1 : -1, d = R.range(10, 44) * out, r = R.range(3, 7) * (0.5 + 0.8 * k), y = R.range(-7, 7) - k * R.range(2, 12);
    p.disc(s * d, y, r, S, 0.42 * (1 - k) * (1 - k * 0.3));
  }
  for (const [m, c, w] of [[1, C[3], 2.2], [0.68, C[4], 1.4]]) {
    const rx = 48 * out * m, ry = rx * 0.42, n = Math.max(24, Math.ceil(rx * 7));
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2;
      p.disc(Math.cos(a) * rx, Math.sin(a) * ry, w * (1 - k) + 0.3, c, 0.75 * (1 - k));
    }
  }
  for (let i = 0; i < 12; i++) {
    const a = -Math.PI / 2 + R.range(-1.25, 1.25), sp = R.range(70, 150), x = Math.cos(a) * sp * t, y = Math.sin(a) * sp * t + 190 * t * t;
    p.disc(x, y, R.range(0.8, 1.7) * (1 - k * 0.5), i % 3 ? C[3] : C[1], 1 - k);
    p.light(x, y, C[2], 0.35 * (1 - k));
  }
  const f = clamp(1 - k / 0.3);
  if (f > 0) {
    p.glow(0, 0, 30, C[2], 0.8 * f);
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2 + 0.2, L = (i % 2 ? 16 : 26) * f;
      p.line(0, 0, Math.cos(a) * L, Math.sin(a) * L * 0.6, WHITE);
    }
    p.disc(0, 0, 8 * f, WHITE, f);
  }
}
