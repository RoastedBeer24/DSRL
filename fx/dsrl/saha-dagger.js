// 사하 던지는 단검: 휘어진 사막 단검. 오른쪽(날 끝)이 진행 방향. 흰 날등과 금빛 배, 붉은 손잡이, 고리 달린 끝. 반짝임이 날을 타고 흐른다. 2배 밀도.
import { fit, WHITE, clamp } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL saha dagger", desc: "A curved desert throwing dagger, point first to the right: pale edge, golden belly, small guard, red wrapped grip with a ring pommel, a glint running down the blade and sandy speed lines.",
  tags: ["dsrl", "projectile", "loop"], size: [64, 28], origin: [36, 14], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#8a3a14", "#d88a20", "#ffd060", "#fff4d0", "#d83a2a"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  for (const [y0, L, w] of [[-3, 18, 1.1], [3.5, 14, 0.9]]) p.each(-34, y0 - 2, -8, y0 + 2, (x, y, sx, sy) => {
    const u = clamp((-10 - x) / L); if (x < -10 && u < 1 && Math.abs(y - y0) < w * (1 - u)) p.blendPx(sx, sy, C[2], 0.75 * (1 - u));
  });
  // 손잡이와 고리
  p.each(-22, -5, -1, 5, (x, y, sx, sy) => {
    const r = Math.abs(Math.hypot(x + 17, y) - 2.7); if (r < 1) p.blendPx(sx, sy, C[2], Math.min(1, (1 - r) * 3));
    if (x > -14 && x < -2 && Math.abs(y) < 1.8) p.blendPx(sx, sy, (((x + y) % 4) + 4) % 4 < 1.4 ? C[0] : C[4], 1);
  });
  // 휘어진 날: 아래로 배가 부르고 끝이 살짝 들린다
  fillPoly(p, [[-1, -3], [9, -3], [17, -4], [25, -6.5], [19, 0.5], [12, 4], [5, 4.4], [-1, 3]], (d, x, y) => {
    if (Math.abs(x - y * 0.5 - 26 * k) < 1.5) return WHITE;
    return d < 1 ? (y > 0 || x > 18 ? C[3] : C[1]) : y > 0.6 ? C[3] : C[2];
  });
  fillPoly(p, [[-3, -5.6], [-0.4, -5.6], [0.8, 0], [-0.4, 5.6], [-3, 5.6]], (d) => (d < 0.8 ? C[1] : C[2]));
}
