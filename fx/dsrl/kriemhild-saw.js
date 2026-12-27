// 톱날 검기: 앞(+x)으로 날아가는 초승달. 앞날에 톱니가 돋아 있고 날을 따라 흐른다. 반복. 높이 약 46.
import { fit, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild saw wave", desc: "A crimson crescent sword-wave flying right, saw teeth running along its leading edge, petals of light torn off its back.",
  tags: ["dsrl", "dragon", "projectile", "loop"], size: [80, 104], density: 2, origin: [48, 52], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a0612", "#a01238", "#ff3a5c", "#ffb0bc", "#ffffff"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, N = 9;
  p.each(-23, -25, 15, 25, (x, y, sx, sy) => {
    const v = y / 23.5; if (Math.abs(v) >= 1) return;
    const env = (1 - v * v), u = ((y + 24) / 48) * N + k, q = u - Math.floor(u);
    const tooth = (q < 0.72 ? q / 0.72 : (1 - q) / 0.28) * 2.7 * env ** 0.6;      // 한쪽으로 누운 톱니
    const fx = 9 - 23 * v * v + tooth, th = 13 * env ** 0.75 + tooth * 0.5, e = fx - x;
    if (e < 0) { if (e > -2.4) p.blendPx(sx, sy, C[2], (1 + e / 2.4) * 0.55); return; }
    if (e < th * 0.24) p.blendPx(sx, sy, C[4], 1);
    else if (e < th * 0.46) p.blendPx(sx, sy, C[3], 0.95);
    else if (e < th) p.blendPx(sx, sy, C[2], 0.85 * (1 - (e / th - 0.46)));
    else { const r = (e - th) / 10, w = Math.sin(y * 0.8 + k * TAU + x * 0.25); if (r < 1 && w > 0.3 + r * 0.45) p.blendPx(sx, sy, C[1], (1 - r) * 0.75); }
  });
}
