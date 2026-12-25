// 노엘의 번개 물약: 번개가 닿은 적에서 튀는 노란 전기 불꽃. 흰 섬광, 짧은 갈래 번개 넷, 튀는 불똥. 0.3초.
import { fit, ease, Rng, clamp, WHITE, bolt } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL noel zap", desc: "An electric spark where lightning lands: a white flash, four short forked bolts and flying sparks.",
  tags: ["dsrl", "lightning", "impact", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 40], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a4a0a", "#ffd23a", "#fff6a0"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 3), k = t / meta.duration;
  if (k >= 0.95) return;
  const fr = Math.floor(t * 30 / 2);                              // 두 프레임마다 번개 모양이 바뀐다
  const R = new Rng(o.seed + fr * 17);
  if (k < 0.25) p.disc(0, 0, 4 * (1 - k * 3), WHITE, 1);
  if (k < 0.7) for (let i = 0; i < 4; i++) {
    const a = (i / 4) * 6.28 + R.range(-0.5, 0.5), L = R.range(8, 14);
    const pts = bolt(R, 0, 0, Math.cos(a) * L, Math.sin(a) * L, { jag: 0.3, depth: 3 });
    for (let j = 1; j < pts.length; j++) TL(p, pts[j - 1][0], pts[j - 1][1], pts[j][0], pts[j][1], j < 3 ? WHITE : C[1], 1 - k);
  }
  const S = new Rng(o.seed);
  for (let i = 0; i < 8; i++) {
    const a = S.range(0, 6.28), d = 3 + S.range(10, 16) * ease.outCubic(k), x = Math.cos(a) * d, y = Math.sin(a) * d + 8 * k * k;
    p.blend(x, y, k < 0.4 ? C[2] : C[1], 1 - k);
  }
}
