// 무명객: 깃·칼바람이 맞은 자리의 작은 바람 터짐(한 번, 0.22초). 짧은 바람 띠 둘이 감겨 돌고, 흰 반짝임과 가루가 튄다.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mumyeong puff", desc: "A small wind hit: two short wind bands curl round, a white glint, a few specks fly off.",
  tags: ["dsrl", "wind", "impact", "one-shot"],
  size: [56, 56], density: 2, origin: [28, 28], duration: 0.22, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  if (u >= 0.97) return;
  const e = ease.outCubic(u), fa = 1 - ease.inQuad(u);
  for (let i = 0; i < 2; i++) {
    const head = i * Math.PI + 0.6 + 3.2 * e, rr = 3 + 7 * e, len = 1.9;
    const n = Math.ceil(len * rr * 1.5);
    for (let j = 0; j <= n; j++) {
      const q = j / n, ang = head - q * len, w = 1.4 * (1 - q);
      for (let v = -w; v <= w; v += 0.5) p.blend(Math.cos(ang) * (rr + v), Math.sin(ang) * (rr + v), q < 0.15 ? WHITE : q < 0.5 ? C[4] : C[2], fa * (1 - q * 0.7));
    }
  }
  const f = 1 - clamp(u / 0.55);
  if (f > 0) {
    const arm = 1.5 + 5 * f;
    p.each(-arm - 1, -arm - 1, arm + 1, arm + 1, (x, y, sx, sy) => {
      const ax = Math.abs(x), ay = Math.abs(y), k = Math.min(ax, ay) * 1.9 + Math.max(ax, ay) / arm;
      if (k < 1) p.blendPx(sx, sy, k < 0.45 ? WHITE : C[4], (1 - k * 0.5) * f);
    });
  }
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, Math.PI * 2), d = R.range(5, 12) * e;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, u < 0.4 ? WHITE : C[3], fa);
  }
}
