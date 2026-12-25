// 노엘의 별이 맞을 때: 흰 빛이 톡 터지며 네 갈래 반짝이가 짧게 뻗고, 작은 금빛·하늘빛 별 조각 다섯이 튀어 흩어진다. 0.35초.
import { fit, ease, Rng, clamp, WHITE, star } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL noel star hit", desc: "A star hit: a white pop, a quick four-ray glint, five tiny gold and sky-blue star bits flying out and fading.",
  tags: ["dsrl", "impact", "one-shot", "arcane"],
  size: [64, 64], density: 2, origin: [32, 32], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#8a6aff", "#ffc83a", "#fff0a0", "#7ae0ff", "#c08aff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  if (k < 0.15) p.disc(0, 0, 3 - k * 8, WHITE, 1);
  const g = clamp(k / 0.45);
  if (g < 1) {
    const L = 3 + 7 * ease.outCubic(g), a = 1 - g;
    TL(p, -L, 0, L, 0, C[2], a); TL(p, 0, -L, 0, L, C[2], a);
    TL(p, -L * 0.4, -L * 0.4, L * 0.4, L * 0.4, C[3], a * 0.6); TL(p, -L * 0.4, L * 0.4, L * 0.4, -L * 0.4, C[3], a * 0.6);
    p.blend(0, 0, WHITE, a);
  }
  for (let i = 0; i < 5; i++) {
    const an = (i / 5) * 6.28 + R.range(-0.3, 0.3), d = 2 + R.range(8, 12) * ease.outCubic(k), x = Math.cos(an) * d, y = Math.sin(an) * d + 4 * k * k;
    const c = i % 2 ? C[3] : C[1];
    p.blend(x, y, k < 0.3 ? WHITE : c, 1 - k);
    p.blend(x + 1, y, c, 0.6 * (1 - k)); p.blend(x - 1, y, c, 0.6 * (1 - k)); p.blend(x, y + 1, c, 0.6 * (1 - k)); p.blend(x, y - 1, c, 0.6 * (1 - k));
  }
}
