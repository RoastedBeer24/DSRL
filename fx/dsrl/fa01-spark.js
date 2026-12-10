// FA-01 유도 스파크: 아주 작은 불티. 방향이 없으니 회전시키지 않아도 된다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 spark", desc: "A tiny homing spark that twinkles between a plus and a cross.",
  tags: ["dsrl", "projectile", "loop"],
  size: [10, 10], origin: [5, 5], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), f = Math.floor((t / meta.duration) * 4) % 4;
  const P = (x, y, c) => p.px(x - 0.5, y - 0.5, c);
  p.rect(-2, -2, 3, 3, C[2]);
  P(0, 0, WHITE);
  if (f % 2 === 0) {                 // 십자
    const n = f === 0 ? 3 : 2;
    for (let d = 1; d <= n; d++) for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) P(dx * d, dy * d, d === 1 ? C[3] : d === 2 ? C[2] : C[1]);
  } else {                           // 엑스
    for (let d = 1; d <= 2; d++) for (const [dx, dy] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) P(dx * d, dy * d, d === 1 ? C[3] : C[1]);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) P(dx, dy, C[3]);
  }
  p.glow(0, 0, 4, C[2], 0.45);
}
