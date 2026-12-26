// 잎 검기: 보리수 잎 모양의 은빛 칼날이 오른쪽(+x)으로 난다. 뒤로 녹색 칼바람이 두 갈래 흐른다. 반복.
import { fit, clamp, mix, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde leaf", desc: "A linden-leaf blade of silver and pale green flying right, twin wisps of cutting wind behind it.",
  tags: ["dsrl", "dragon", "projectile", "loop"], size: [72, 44], density: 2, origin: [46, 22], duration: 0.4, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#0e3a30", "#1f9a70", "#7af0c0", "#e2fff4", "#ffffff"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, sq = 0.82 + 0.18 * Math.cos(k * TAU);
  p.each(-22, -10, 12, 10, (x, y, sx, sy) => {
    for (const s of [-1, 1]) {   // 칼바람
      const u = (-x - 2) / 20; if (u <= 0 || u >= 1) continue;
      const cy = s * (3.2 + 1.2 * Math.sin(u * 5 - k * TAU + s)), d = Math.abs(y - cy), w = 1.3 * (1 - u);
      if (d < w) p.blendPx(sx, sy, u < 0.35 ? C[2] : C[1], (1 - u) * 0.85);
    }
    // 잎: 뾰족한 끝이 앞(+x), 뒤가 하트처럼 갈라진다
    const Y = y / sq, u = (x + 7.5) / 17; if (u < -0.12 || u > 1) return;
    const w = 6.1 * Math.sin(Math.PI * clamp(u * 0.96 + 0.13) ** 0.72) * (1 - u * 0.25), notch = x < -4.6 && Math.abs(Y) < (-4.6 - x) * 0.9;
    const e = Math.abs(Y) - w;
    if (e > 0 || notch) { if (e < 2 && !notch) p.blendPx(sx, sy, C[2], (1 - e / 2) ** 2 * 0.45); return; }
    const vein = Math.abs(Y) < 0.5 || Math.abs(((x + 20 - Math.abs(Y) * 0.9) % 3.4) - 1.7) < 0.3;
    p.blendPx(sx, sy, e > -0.9 ? C[4] : vein ? C[1] : Y < 0 ? C[3] : mix(C[2], C[3], 0.35), 1);
  });
}
