// 파순: 환희가 하늘을 덮는 순간 (0.8초). 금빛 물결이 원점에서 온 화면으로 번지고 꽃잎이 함께 쓸려 간다.
import { fit, ease, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL pasun rapture", desc: "A wave of golden light with rose petals sweeps outward from the origin and thins into sparkles.",
  tags: ["dsrl", "wave", "light", "one-shot"], size: [320, 320], density: 2, origin: [160, 160], duration: 0.8, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#a86a10", "#ffcf4a", "#fff4c8", "#ff8ab8", "#ffe0ee"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const R = 76 * ease.outCubic(k), a = 1 - ease.inQuad(k);
  if (k < 0.3) p.glow(0, 0, 40, C[1], 0.7 * (1 - k / 0.3));
  for (let j = 0; j < 3; j++) p.ring(0, 0, Math.max(1, R - j * 5), 2 - (j > 0), [C[2], C[1], C[0]][j], a * (0.9 - j * 0.25));
  for (let i = 0; i < 56; i++) {
    const th = rand(i, 1) * TAU, r = R * (0.55 + 0.45 * rand(i, 2)), x = Math.cos(th) * r, y = Math.sin(th) * r;
    const tx = -Math.sin(th + k * 3), ty = Math.cos(th + k * 3), c = i % 3 ? C[3] : C[4];
    p.blend(x, y, c, a); p.blend(x + tx, y + ty, c, a); if (i % 2) p.blend(x - tx, y - ty, C[3], a * 0.8);
  }
  for (let i = 0; i < 40; i++) {
    const th = rand(i, 7) * TAU, r = R * rand(i, 8);
    if (rand(i, 9 + Math.floor(t * 12)) > 0.5) p.blend(Math.cos(th) * r, Math.sin(th) * r, C[2], a * 0.9);
  }
}
