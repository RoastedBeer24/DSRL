// 파순: 감로를 마신 순간 (0.6초). 금빛 물방울이 솟아 고리가 되고 분홍 김이 피어오른다. 원점이 마신 자리.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL pasun nectar", desc: "Golden nectar splashes up into a crown of drops, a ring spreads and pink steam curls upward.",
  tags: ["dsrl", "nectar", "pickup", "one-shot"], size: [112, 128], density: 2, origin: [56, 80], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#8a5a10", "#ffcf4a", "#fff0b0", "#ff8ab8", "#ffd4e6"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  if (k < 0.35) p.glow(0, 0, 15, C[1], 0.8 * (1 - k / 0.35));
  for (let i = 0; i < 12; i++) {
    const th = i / 12 * TAU, u = clamp(k / 0.75), R = 5 + 17 * ease.outCubic(u), h = 20 * u * (1 - u) * 2.2;
    const x = Math.cos(th) * R, y = Math.sin(th) * R * 0.45 - h, a = 1 - ease.inQuad(u);
    p.blend(x, y, C[2], a); p.blend(x + 1, y, C[1], a); p.blend(x, y + 1, C[1], a); p.blend(x, y + 2, C[0], a * 0.7);
  }
  for (let i = 0; i < 3; i++) for (let s = 0; s < 14; s++) {
    const y = -4 - k * 22 - s * 1.1, x = (i - 1) * 7 + Math.sin(s * 0.5 + k * 9 + i * 2) * 2.4, a = clamp(k * 5) * (1 - k) * (1 - s / 14);
    p.blend(x, y, s % 3 ? C[3] : C[4], a * 0.8);
  }
  p.ring(0, 0, 4 + 20 * ease.outCubic(k), 1, C[2], 0.8 * (1 - k));
  if (k < 0.18) p.disc ? p.disc(0, 0, 4 * (1 - k * 4), WHITE) : p.blend(0, 0, WHITE, 1);
}
