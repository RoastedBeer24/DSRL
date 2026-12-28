// 네지 리벳탄: 둥근 머리와 곧은 몸통이 보이는 놋쇠 리벳. 몸통 끝이 앞(오른쪽)이고, 머리 뒤로 초록 태엽빛이 짧게 분다.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL neji shot", desc: "A brass rivet flying shank-first to the right: domed head behind, chamfered tip ahead, a glint sliding along the shank and a short green clockwork flare trailing.",
  tags: ["dsrl", "projectile", "loop"], size: [44, 22], origin: [28, 11], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#6a3c10", "#c88a30", "#ffd880", "#30d880", "#c8ffe0"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, q = 0.5 - 0.5 * Math.cos(k * TAU);
  // 초록 꼬리빛
  p.each(-27, -6, -4, 6, (x, y, sx, sy) => {
    const u = clamp((-x - 4) / (19 + 3 * q)), w = 5 * (1 - u); if (u >= 1 || Math.abs(y) > w) return;
    p.blendPx(sx, sy, Math.abs(y) < w * 0.45 ? C[4] : C[3], (1 - u) ** 1.2 * 0.95);
  });
  // 몸통
  fillPoly(p, [[-3, -2.7], [9, -2.7], [12.5, -1.2], [12.5, 1.2], [9, 2.7], [-3, 2.7]], (d, x, y) => {
    if (Math.abs(x - (-2 + 13 * k)) < 1.1) return WHITE;
    return d < 0.9 && y > 0 ? C[0] : y < -0.6 ? C[2] : C[1];
  });
  // 둥근 머리 (뒤쪽)
  p.each(-10, -8, -1, 8, (x, y, sx, sy) => {
    const r = Math.hypot((x + 2) / 6.2, y / 6.6); if (x > -2 || r > 1.08) return;
    const a = Math.min(1, (1.08 - r) * 8);
    p.blendPx(sx, sy, Math.hypot(x + 5, y + 2.6) < 1.4 ? WHITE : r > 0.84 ? (y > 0 ? C[0] : C[1]) : y < 0 ? C[2] : C[1], a);
  });
}
