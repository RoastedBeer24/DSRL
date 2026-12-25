// 파순: 검은 꽃이 피었다가 꽃잎 다섯 장으로 터지는 순간 (0.55초). 원점이 꽃 가운데.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL pasun black bloom", desc: "A black flower with a crimson rim snaps open, five petals fly apart and embers drift.",
  tags: ["dsrl", "flower", "burst", "one-shot"], size: [128, 128], density: 2, origin: [64, 64], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#14060e", "#5a1030", "#e02a5a", "#ff8aac", "#ffd878"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const g = ease.outCubic(clamp(k / 0.3)), sh = ease.outCubic(clamp((k - 0.22) / 0.78)), a = 1 - ease.inQuad(clamp((k - 0.35) / 0.65));
  if (k < 0.3) p.glow(0, 0, 13, C[2], 0.8 * (1 - k / 0.3));
  for (let i = 0; i < 5; i++) {
    const th = i / 5 * TAU - Math.PI / 2 + sh * 0.5, R = 6 * g + sh * 20, L = 7 * g * (1 - 0.35 * sh);
    const ux = Math.cos(th), uy = Math.sin(th);
    for (let y = -8; y <= 8; y++) for (let x = -8; x <= 8; x++) {
      const u = (x * ux + y * uy) / L, v = (-x * uy + y * ux) / (L * 0.5), d = u * u + v * v;
      if (d > 1) continue;
      p.blend(Math.round(ux * R + x), Math.round(uy * R + y), d > 0.62 ? C[2] : d > 0.4 ? C[1] : C[0], a);
    }
  }
  if (k < 0.45) { p.blend(0, 0, WHITE, 1); for (const [x, y] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x, y, C[4], 0.9 * (1 - k)); }
  for (let i = 0; i < 14; i++) {
    const th = rand(i, 1) * TAU, r = 6 + sh * (12 + rand(i, 2) * 14);
    if (sh > 0) p.blend(Math.cos(th) * r, Math.sin(th) * r - sh * 3, rand(i, 3) < 0.4 ? C[4] : C[3], a * 0.9);
  }
  p.ring(0, 0, 5 + 24 * ease.outCubic(k), 1, C[2], 0.55 * (1 - k));
}
