// 파순: 땅에서 가시덤불이 돋는 순간 (0.6초). 원점이 바닥 가운데, 위로 자란다. 칸 폭에 맞춰 늘려 쓴다.
import { fit, ease, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL pasun briar", desc: "Black thorny vines with crimson tips shoot up from the ground, quiver and sink.",
  tags: ["dsrl", "thorn", "ground", "one-shot"], size: [184, 144], density: 2, origin: [92, 140], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#12060e", "#3a1022", "#8a1838", "#ff4a70", "#ffc0d0"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const g = ease.outCubic(clamp(k / 0.25)), a = 1 - ease.inQuad(clamp((k - 0.6) / 0.4));
  for (let i = 0; i < 9; i++) {
    const x0 = -40 + i * 10 + (rand(i, 1) - 0.5) * 5, H = (34 + rand(i, 2) * 30) * g, bend = (rand(i, 3) - 0.5) * 14;
    for (let s = 0; s < H; s++) {
      const u = s / H, x = x0 + bend * u * u + Math.sin(s * 0.25 + i) * 1.5, w = 2.2 * (1 - u) + 0.4;
      for (let q = -Math.ceil(w); q <= Math.ceil(w); q++) if (Math.abs(q) <= w) p.blend(x + q, -s, Math.abs(q) > w - 1 ? C[2] : C[0], a);
      if (s % 7 === 3 && s < H - 4) { const d = (s / 7 | 0) % 2 ? 1 : -1; for (let q = 1; q < 5; q++) p.blend(x + d * (w + q), -s - q * 0.6, q > 2 ? C[3] : C[2], a); }
      if (u > 0.92) p.blend(x, -s, C[4], a);
    }
  }
  if (k < 0.3) for (let x = -44; x <= 44; x++) p.blend(x, 0, C[3], 0.8 * (1 - k / 0.3));
}
