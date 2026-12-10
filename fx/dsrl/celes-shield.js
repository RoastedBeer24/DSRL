// 셀레스 빛의 방패: 기체 앞(위)에 뜨는 호 모양 방패. 위로 볼록하다. 회전시키지 않고 그대로 그린다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes shield", desc: "An arc-shaped shield of light, convex upward, with a highlight sliding along its rim.",
  tags: ["dsrl", "shield", "loop"],
  size: [40, 18], origin: [20, 15], duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, ph = k * TAU;
  const R = 16.7, cy = 4.7, a0 = Math.PI + 0.29, a1 = TAU - 0.29;
  // 안쪽 옅은 막
  p.arc(0, cy, R - 2, 4, a0 + 0.1, a1 - 0.1, (u, v) => (v > 0.5 ? C[1] : C[0]),
    (u, v) => (0.15 + 0.4 * v) * Math.sin(Math.PI * u) * (0.8 + 0.2 * Math.sin(ph)));
  // 테두리
  p.arc(0, cy, R, (u) => 1.2 + 1.6 * Math.sin(Math.PI * u), a0, a1, (u, v) => {
    const d = Math.abs(u - k), hl = Math.min(d, 1 - d) < 0.09;   // 한 바퀴 도는 반짝임
    if (hl) return WHITE;
    return v > 0.55 ? C[3] : C[2];
  });
  // 양 끝 매듭
  for (const s of [-1, 1]) { p.px(s * 16 - 0.5, -0.5, C[3]); p.px(s * 17 - 0.5, 0.5, C[1]); }
  p.glow(0, -8, 9, C[2], 0.25 + 0.08 * Math.sin(ph));
}
