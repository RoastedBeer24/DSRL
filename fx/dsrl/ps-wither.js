// 파순: 쫓아오던 꽃잎이 시드는 순간 (0.4초). 색이 바래며 부스러져 내린다.
import { fit, ease, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL pasun wither", desc: "A pink petal loses its colour and crumbles into falling dust.",
  tags: ["dsrl", "petal", "fade", "one-shot"], size: [48, 56], density: 2, origin: [24, 20], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a2430", "#8a5a70", "#ff9cc4", "#fff0f6"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 1) return;
  const f = ease.inQuad(k);
  if (k < 0.25) p.glow(0, 0, 6, C[2], 0.5 * (1 - k * 4));
  for (let i = 0; i < 22; i++) {
    const th = rand(i, 1) * TAU, r = Math.sqrt(rand(i, 2)) * 3.6;
    const x = Math.cos(th) * r * 1.5 + (rand(i, 3) - 0.5) * 8 * k, y = Math.sin(th) * r + f * (6 + rand(i, 4) * 10);
    p.blend(x, y, k < 0.2 ? C[3] : k < 0.45 ? C[2] : rand(i, 5) < 0.5 ? C[1] : C[0], clamp(1.2 - k * (1 + rand(i, 6) * 0.5)));
  }
}
