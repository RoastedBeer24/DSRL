// 긴 칼금: 가로(+x축 양쪽)로 한 번에 그어지는 가는 섬광. 게임이 돌려 쓴다. 0.4초. 왼쪽에서 오른쪽으로 그어지고 바람이 위아래로 찢긴다.
import { fit, ease, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde line", desc: "A long horizontal razor cut drawn in one instant: white core, green wind shearing off both sides, a few leaves.",
  tags: ["dsrl", "dragon", "slash", "one-shot"], size: [600, 72], density: 2, origin: [300, 36], duration: 0.4, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#0c3028", "#2cc48c", "#7affcc", "#dcfff2", "#ffffff"], seed: 3 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.96) return;
  const f = -148 + 296 * ease.outCubic(clamp((k + 0.12) / 0.3)), out = clamp((k - 0.2) / 0.76), w0 = 7.5 * (1 - out) ** 1.5;
  p.each(-148, -17, 148, 17, (x, y, sx, sy) => {
    if (x > f) return;
    const q = 1 - Math.abs(x) / 149, w = w0 * q ** 0.45 + 0.3, d = Math.abs(y);
    if (d < w * 0.42) p.blendPx(sx, sy, C[4], 1); else if (d < w * 0.7) p.blendPx(sx, sy, C[3], 1); else if (d < w) p.blendPx(sx, sy, C[2], 0.95);
    else {   // 찢긴 바람
      const e = (d - w) / (9 * q + 1), n = Math.sin(x * 0.21 + (y > 0 ? 2 : 0) + k * 5) + 0.6 * Math.sin(x * 0.47 - k * 9);
      if (e < 1 && n > e * 1.6 - 0.1 + out * 0.9) p.blendPx(sx, sy, e < 0.4 ? C[2] : C[1], (1 - e) * 0.7 * (1 - out * 0.6));
    }
  });
  for (let i = 0; i < 26; i++) {
    const x0 = R.range(-140, 140), s = clamp(k * R.range(0.9, 1.4)), sd = i % 2 ? 1 : -1, z = R.range(1.8, 3.2) * (1 - s), q = s * 6 + i; if (x0 > f || s >= 1) continue;
    const x = x0 + 8 * s, y = sd * (2 + R.range(6, 13) * ease.outCubic(s));
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[2] : C[3]);
  }
}
