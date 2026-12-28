// 리베타 기총 예광탄: 뾰족한 탄두와 가늘고 긴 빛줄기. 탄두 뒤가 살짝 잘록하고 줄기에 흐르는 마디가 있다. 오른쪽이 진행 방향. 2배 밀도.
import { fit, WHITE, clamp } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL rivetta tracer", desc: "A machine-gun tracer round flying right: a sharp ogive bullet head with a hot edge and a long thin burning streak with running beads of light.",
  tags: ["dsrl", "projectile", "loop"], size: [72, 16], origin: [54, 8], density: 2, duration: 0.15, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#a02818", "#ff6a2c", "#ffc070", "#fff0d0", "#ffffff"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-52, -4, 0, 4, (x, y, sx, sy) => {
    const u = clamp(-x / 50), w = 2.7 * (1 - u) ** 0.7 * (0.82 + 0.3 * Math.sin((x / 10 + k) * Math.PI * 2)), e = Math.abs(y) / Math.max(w, 0.01);
    if (e < 1.15 && u < 1) p.blendPx(sx, sy, e < 0.45 && u < 0.6 ? C[3] : e < 0.8 ? C[2] : C[1], Math.min(1, (1.15 - e) * 4) * (1 - u) ** 0.5);
  });
  fillPoly(p, [[14, 0], [9, 2.3], [3, 3.6], [-4, 3.6], [-4, -3.6], [3, -3.6], [9, -2.3]], (d, x, y) => (x < -1.8 ? C[1] : Math.abs(y) < 1.2 || d > 1.9 ? WHITE : d < 0.9 ? C[2] : C[3]));
}
