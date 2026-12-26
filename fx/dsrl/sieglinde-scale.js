// 용혈의 비늘: 붉은 용비늘 열둘이 기체 둘레에 고리로 떠서 차례로 빛난다. 반복. 반지름 24.
import { fit, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde scale", desc: "A ring of twelve crimson dragon scales, overlapping; a hot glint runs around it.",
  tags: ["dsrl", "dragon", "ward", "loop"], size: [128, 128], density: 2, origin: [64, 64], duration: 1.2, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#24060c", "#7a1220", "#d8303c", "#ff8a6a", "#ffe8c8"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, N = 12;
  p.each(-31, -31, 31, 31, (x, y, sx, sy) => {
    const r = Math.hypot(x, y); if (r < 17 || r > 31) return;
    const a = ((Math.atan2(y, x) / TAU) * N + N * 2) % N;
    for (const i of [Math.floor(a) + 1, Math.floor(a)]) {        // 앞 비늘이 뒤 비늘을 덮는다
      const v = (r - 18) / 11;
      const uu = (a - i) * 1.02 - 0.1; if (uu < -0.62 || uu > 0.62) continue;
      const w = 0.6 * (v < 0.4 ? 1 : 1 - ((v - 0.4) / 0.6) ** 1.25), e = Math.abs(uu) - w;
      if (e > 0 || v < 0 || v > 1) continue;
      const gl = clamp(1 - Math.abs((((i / N - k) % 1) + 1.5) % 1 - 0.5) * 6);
      p.blendPx(sx, sy, e > -0.09 || v > 0.92 ? (gl > 0.3 ? C[4] : C[3]) : Math.abs(uu) < 0.05 ? C[3] : v > 0.55 ? (gl > 0.5 ? C[3] : C[2]) : v > 0.25 ? C[2] : C[1], 0.95);
      return;
    }
  });
}
