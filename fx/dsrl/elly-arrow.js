// 엘리 화살: 미늘이 달린 흰 화살촉, 곧은 살대, 나뭇잎 깃 두 장. 오른쪽이 진행 방향. 뒤로 연둣빛 잔광이 가늘게 이어진다. 2배 밀도.
import { fit, WHITE, clamp } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL elly arrow", desc: "A slim elven arrow flying right: barbed white-green head, straight pale shaft, two veined leaf fletchings and a thin green light trail.",
  tags: ["dsrl", "projectile", "loop"], size: [76, 24], origin: [48, 12], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1c5a28", "#3cc05a", "#a8f47a", "#eaffd8", "#e8cc90"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-47, -3, -20, 3, (x, y, sx, sy) => {
    const u = clamp((-20 - x) / 27), w = 2.4 * (1 - u); if (Math.abs(y) < w) p.blendPx(sx, sy, C[2], (1 - u) * 0.8);
  });
  p.each(-26, -1, 6, 1, (x, y, sx, sy) => { if (Math.abs(y) < 0.95) p.blendPx(sx, sy, y < 0 ? C[3] : C[4], 1); });
  for (const s of [-1, 1]) fillPoly(p, [[-13, s * 0.9], [-17, s * 4.4], [-23, s * 6.6], [-29, s * 6], [-26, s * 3], [-25, s * 0.9]], (d, x, y) => (d < 0.9 ? C[0] : Math.abs(Math.abs(y) - (-13 - x) * 0.34) < 0.6 ? C[2] : C[1]));
  fillPoly(p, [[17, 0], [8, 3.2], [1, 6.2], [4.5, 1.4], [4.5, -1.4], [1, -6.2], [8, -3.2]], (d, x, y) => (Math.abs(x - 2 - 15 * k) < 1.4 || Math.abs(y) < 0.7 ? WHITE : d < 0.9 ? C[2] : C[3]));
}
