// 벌어지는 상처: 스쳐 벤 자리에 은빛 실금이 떨리다가(0~0.45초) 한순간 벌어지며 터진다. 0.85초. 원점은 적의 가운데.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde scar", desc: "A hairline silver cut trembles on the target, then bursts open into crossing green-white gashes and flung leaves.",
  tags: ["dsrl", "dragon", "slash", "impact", "one-shot"], size: [160, 160], density: 2, origin: [80, 80], duration: 0.85, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#0c3028", "#1f9a70", "#6af0ba", "#dcfff2", "#ffffff"], seed: 8 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), b = (t - 0.45) / 0.38;
  if (b >= 1) return;
  const cut = (ang, L, w, c0, c1, c2) => {
    const cs = Math.cos(ang), sn = Math.sin(ang);
    p.each(-39, -39, 39, 39, (x, y, sx, sy) => {
      const u = x * cs + y * sn, v = -x * sn + y * cs + 0.004 * u * u, q = 1 - Math.abs(u) / L; if (q <= 0) return;
      const e = Math.abs(v) / (w * q ** 0.6 + 0.35);
      if (e < 0.4) p.blendPx(sx, sy, c0, 1); else if (e < 0.75) p.blendPx(sx, sy, c1, 1); else if (e < 1) p.blendPx(sx, sy, c2, 0.9);
      else if (e < 2) p.blendPx(sx, sy, c2, (2 - e) * 0.25);
    });
  };
  if (b < 0) {
    const g = clamp(t / 0.08), j = Math.sin(t * 90) * 0.5 * (t / 0.45);
    cut(-0.75 + j * 0.05, 24 * g, 0.5 + 0.5 * (t / 0.45), C[4], C[3], C[1]);
    return;
  }
  const w = 5.2 * (1 - b) ** 1.5, g = ease.outCubic(clamp(b / 0.25));
  if (b < 0.25) p.disc(0, 0, 14 * (1 - b * 2), C[3], 0.7);
  cut(-0.75, 30 + 7 * g, w, C[4], C[3], C[2]);
  cut(0.55, 22 + 8 * g, w * 0.75, C[4], C[2], C[1]);
  cut(-1.95, 17 + 8 * g, w * 0.5, C[3], C[2], C[1]);
  for (let i = 0; i < 16; i++) {
    const a = R.range(0, TAU), s = clamp(b * R.range(0.95, 1.4)), d = 6 + R.range(16, 30) * ease.outCubic(s), z = R.range(2, 3.6) * (1 - s), q = a + s * 6; if (s >= 1) continue;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[2] : C[3]);
  }
}
