// 갈고리: 오른쪽(+x)으로 날아가는 세 갈래 무쇠 갈고리. 끝에 붉은 빛이 맺혀 흔들린다. 반복. 원점은 사슬이 물리는 고리.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild hook", desc: "A three-pronged iron grapnel flying right, crimson glints on the barbs. Origin at the chain ring.",
  tags: ["dsrl", "dragon", "hook", "loop"], size: [80, 72], density: 2, origin: [12, 36], duration: 0.4, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#0c080c", "#4a424e", "#9a92a2", "#f0e8f2", "#ff4a64"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = 0.5 + 0.5 * Math.sin((t / meta.duration) * Math.PI * 2);
  const seg = (x, y, a, b, r0, r1) => { const dx = b[0] - a[0], dy = b[1] - a[1], u = clamp(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy)); return Math.hypot(a[0] + dx * u - x, a[1] + dy * u - y) - (r0 + (r1 - r0) * u); };
  const arm = (x, y, s) => { const P = [[15, 0], [24, 3 * s], [29, 8 * s], [27, 13.5 * s], [21, 15.5 * s], [15.5, 13 * s]]; let d = 9; for (let i = 0; i < 5; i++) d = Math.min(d, seg(x, y, P[i], P[i + 1], 2.1 - i * 0.3, 1.8 - i * 0.32)); return Math.min(d, seg(x, y, [15.5, 13 * s], [18, 9.5 * s], 0.5, 0.2)); };
  p.each(-6, -18, 34, 18, (x, y, sx, sy) => {
    const ring = Math.abs(Math.hypot(x, y) - 3.4) - 1.2, stem = seg(x, y, [4, 0], [27, 0], 1.7, 2.1), tip = seg(x, y, [26, 0], [33, 0], 2.6, 0.1);
    const d = Math.min(ring, stem, tip, arm(x, y, 1), arm(x, y, -1));
    if (d < 0) { const l = 0.55 - y * 0.03 - d * 0.18; p.blendPx(sx, sy, d > -0.5 ? C[0] : l > 0.78 ? C[3] : l > 0.5 ? C[2] : C[1], 1); }
    else if (d < 2.6) p.blendPx(sx, sy, C[4], (1 - d / 2.6) ** 2 * (0.25 + 0.3 * k));
  });
  for (const [x, y] of [[33, 0], [16, 12.5], [16, -12.5]]) p.disc(x, y, 0.9 + 0.7 * k, C[4], 0.9);
}
