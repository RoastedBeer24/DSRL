// 시페르비아: 별이 쌀알로 갈라질 때 (0.4초). 원점이 별 가운데. 금빛 네 갈래 반짝임과 작은 금가루.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia star split", desc: "A golden four-point twinkle pops where the star splits, with a pinch of gold dust.",
  tags: ["dsrl", "spark", "gold", "one-shot"], size: [64, 64], density: 2, origin: [32, 32], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#8a5a10", "#e8c060", "#fff0b0", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 1) return;
  const a = 1 - ease.inQuad(k), L = 2 + 9 * Math.sin(Math.min(1, k / 0.6) * Math.PI);
  for (let i = -L; i <= L; i++) {
    const f = 1 - Math.abs(i) / (L + 1);
    p.blend(i, 0, f > 0.7 ? WHITE : f > 0.4 ? C[2] : C[1], f * a); p.blend(0, i, f > 0.7 ? WHITE : f > 0.4 ? C[2] : C[1], f * a);
  }
  p.glow(0, 0, 4, C[1], 0.5 * a);
  for (let i = 0; i < 8; i++) {
    const th = rand(i, 4) * TAU, r = 3 + ease.outCubic(k) * (8 + rand(i, 5) * 6);
    p.blend(Math.cos(th) * r, Math.sin(th) * r + k * 3, rand(i, 6) < 0.3 ? WHITE : C[2], a);
  }
}
