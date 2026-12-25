// 멜리사: 일벌이 떨어진다 (0.55초. 원점이 일벌 자리). 노란 털뭉치가 퐁 터지고, 날개 두 장이 팔랑이며 떨어지고,
// 줄무늬 조각과 작은 별이 튄다.
// 색: palette(꿀 금, 어두운 → 밝은), black(줄무늬), wing(날개)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa bee pop", desc: "A worker bee knocked out: a puff of yellow fuzz, two little wings fluttering down, striped bits and tiny stars flying off.",
  tags: ["dsrl", "nature", "death", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 36], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#6a3a08", "#c07a10", "#ffc23a", "#ffe890", "#ffffff"],
    black: ["#120a04", "#3a2814"], wing: ["#d0801a", "#ffe8b0"], seed: 4,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), K = fit(o.black, 2), Wg = fit(o.wing, 2), D = meta.duration;
  if (t >= D - 0.01) return;
  // 털뭉치 연기: 노랗게 부풀었다 옅어진다
  const R = rng(o.seed);
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, 6.28), d = R.range(2, 7), r = R.range(3, 5);
    const q = clamp(t / 0.45), x = Math.cos(a) * d * (0.4 + q), y = Math.sin(a) * d * (0.4 + q) - q * 3;
    p.disc(x, y, r * (0.6 + 0.6 * ease.outCubic(q)), (dd) => dd < 0.5 ? C[4] : C[3], (dd) => (1 - dd) * 0.55 * (1 - q));
  }
  if (t < 0.06) p.disc(0, 0, 6, WHITE, 0.9);
  // 날개 두 장: 팔랑이며 떨어진다
  for (const sd of [-1, 1]) {
    const x = sd * (4 + t * 20) + Math.sin(t * 18 + sd) * 2, y = -2 + t * 30 + t * t * 40;
    const a = Math.sin(t * 14 + sd) * 0.8, fa = 1 - ease.inQuad(clamp(t / (D - 0.02)));
    p.each(x - 4, y - 4, x + 4, y + 4, (xx, yy, sx, sy) => {
      const dx = xx - x, dy = yy - y, u = dx * Math.cos(a) + dy * Math.sin(a), v = -dx * Math.sin(a) + dy * Math.cos(a);
      const e = (u / 3.4) ** 2 + (v / 1.8) ** 2;
      if (e <= 1) p.blendPx(sx, sy, e > 0.6 ? Wg[1] : Wg[0], fa * 0.75);
    });
  }
  // 줄무늬 조각
  for (let i = 0; i < 6; i++) {
    const a = R.range(-3, 0.2), sp = R.range(28, 46);
    const x = Math.cos(a) * sp * t, y = Math.sin(a) * sp * t + 90 * t * t, fa = 1 - clamp(t / 0.5);
    p.blend(x, y, i % 2 ? K[1] : C[2], fa); p.blend(x + 1, y, i % 2 ? C[2] : K[0], fa);
  }
  // 작은 별
  for (let i = 0; i < 4; i++) {
    const a = -Math.PI / 2 + (i - 1.5) * 0.7, d = 6 + 12 * ease.outCubic(clamp(t / 0.35)), fa = 1 - clamp((t - 0.15) / 0.35);
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    if (fa <= 0) continue;
    p.blend(x, y, WHITE, fa); p.blend(x + 1, y, C[3], fa * 0.8); p.blend(x - 1, y, C[3], fa * 0.8); p.blend(x, y + 1, C[3], fa * 0.8); p.blend(x, y - 1, C[3], fa * 0.8);
    p.light(x, y, C[2], 0.3 * fa);
  }
}
