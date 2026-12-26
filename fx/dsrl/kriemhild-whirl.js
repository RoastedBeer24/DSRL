// 말뚝 둘레 휩쓸기: 사슬 끝의 톱날 대검이 한 바퀴 돌며 톱니 난 고리를 새긴다. 0.4초. 판정 반지름 50.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild whirl", desc: "A saw-toothed greatsword on a chain whirls once around a stake: a serrated crimson disc-slash of radius 50, petals flung outward.",
  tags: ["dsrl", "dragon", "slash", "one-shot"], size: [240, 240], density: 2, origin: [120, 120], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0612", "#a01030", "#ff3a58", "#ffb0ba", "#ffffff"], seed: 9 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.96) return;
  const head = -2.2 + 1.25 * TAU * ease.outCubic(clamp(k / 0.45)), out = clamp((k - 0.4) / 0.55);
  p.each(-58, -58, 58, 58, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x), back = (((head - a) % TAU) + TAU) % TAU;
    if (back > (head + 2.2)) return;
    const age = back / TAU, fade = clamp(1 - age * 0.75 - out * 1.1);
    if (fade <= 0) return;
    const saw = 1 - (((a / TAU) * 40 % 1) + 1) % 1, e = 49 + 3.5 * saw - r, w = 17 * fade + 1;
    if (e < 0) { if (e > -3) p.blendPx(sx, sy, C[1], (1 + e / 3) * 0.5 * fade); return; }
    if (e < w) { const q = e / w; p.blendPx(sx, sy, q < 0.16 ? C[4] : q < 0.34 ? C[3] : q < 0.72 ? C[2] : C[1], q < 0.72 ? 1 : 0.85); }
    else p.blendPx(sx, sy, C[1], 0.22 * fade * (r / 50));
  });
  for (let i = 0; i < 26; i++) {
    const a = R.range(0, TAU), s = clamp((k - R.range(0, 0.25)) / 0.62), d = 44 + 14 * ease.outCubic(s), z = R.range(1.8, 3) * (1 - s), q = a + s * 5;
    if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a + s * 0.6) * d, y = Math.sin(a + s * 0.6) * d;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[2] : C[3]);
  }
}
