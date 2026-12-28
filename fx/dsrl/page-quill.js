// 페이지 깃펜: 살짝 휜 깃털과 금 펜촉. 오른쪽(펜촉)이 진행 방향. 깃가지 결이 어긋나고, 뒤로 보랏빛 잉크 방울이 떨어져 흐려진다. 2배 밀도.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL page quill", desc: "A flying feather quill, nib first: a split golden nib, white shaft, a curved violet vane with slanted barbs and a notch, ink droplets falling away behind.",
  tags: ["dsrl", "projectile", "loop"], size: [72, 32], origin: [46, 16], density: 2, duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a2080", "#7a58d8", "#b8a4ff", "#f0eaff", "#ffce54"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, bend = (x) => -0.006 * Math.max(0, 2 - x) ** 2 * (1 + 0.12 * Math.sin(k * TAU));
  // 잉크 방울
  for (let i = 0; i < 3; i++) {
    const u = (k + i / 3) % 1, x = -26 - 16 * u, y = (i - 1) * 3 - 4 + 4 * u, r = 2.1 * (1 - u) + 0.3;
    p.each(x - 3, y - 3, x + 3, y + 3, (a, b, sx, sy) => { const d = r + 0.5 - Math.hypot(a - x, b - y); if (d > 0) p.blendPx(sx, sy, C[1], Math.min(1, d) * (1 - u) * 0.9); });
  }
  // 깃털: 위쪽 깃판이 넓고 아래쪽은 좁다. 비스듬한 깃가지 결과 갈라진 틈 하나
  p.each(-32, -14, 4, 10, (x, y, sx, sy) => {
    const u = (x + 31) / 33; if (u < 0 || u > 1) return;
    const cy = bend(x), v = y - cy, prof = Math.sin(Math.min(1, u * 1.08) ** 0.62 * Math.PI) ** 0.75;
    const w = v < 0 ? 8.2 * prof : 4.6 * prof, e = Math.abs(v) / Math.max(w, 0.01);
    if (Math.abs(v) < 0.85 && u > 0.1) { p.blendPx(sx, sy, C[3], 1); return; }
    if (e > 1.06) return;
    const g = x + Math.abs(v) * 1.25;                                                      // 뒤로 누운 결
    if (v < 0 && Math.abs(g + 17) < 1 && e > 0.3) return;                                    // 갈라진 틈
    const st = ((g % 4) + 4) % 4 < 1.1;
    p.blendPx(sx, sy, e > 0.84 ? C[0] : st ? C[1] : v < 0 ? C[2] : C[1], Math.min(1, (1.06 - e) * 6));
  });
  // 깃대와 갈라진 금 펜촉
  fillPoly(p, [[0, -1], [6, -1.2], [6, 1.2], [0, 1]], () => C[3]);
  fillPoly(p, [[5, -2.4], [9, -2.8], [18, 0], [9, 2.8], [5, 2.4]], (d, x, y) => (x > 9 && Math.abs(y) < 0.55 ? C[0] : Math.abs(x - (5 + 13 * k)) < 1.2 ? WHITE : C[4]));
}
