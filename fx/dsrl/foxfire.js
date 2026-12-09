// 여우불: 푸른 혼불. 둥근 몸통 위로 꼬리가 좌우로 일렁이며 올라간다. 이음매 없는 반복.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL foxfire", desc: "A small blue spirit flame: round body, a tail that sways upward. Seamless loop.",
  tags: ["dsrl", "fire", "loop"],
  size: [16, 24], origin: [8, 17], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  // 꼬리: 위로 갈수록 가늘어지는 원들을 위상차를 두고 흔든다
  for (let i = 7; i >= 1; i--) {
    const u = i / 7, y = -2 - u * 11 - Math.sin(ph + u * 2) * 0.8, x = Math.sin(ph - u * 3.2) * (0.4 + u * 2.2), r = 3.6 * (1 - u) + 0.6;
    p.circle(x, y, r + 0.9, C[0]);
  }
  p.circle(0, 0, 5.2, C[0]);
  for (let i = 7; i >= 1; i--) {
    const u = i / 7, y = -2 - u * 11 - Math.sin(ph + u * 2) * 0.8, x = Math.sin(ph - u * 3.2) * (0.4 + u * 2.2), r = 3.6 * (1 - u) + 0.6;
    p.circle(x, y, r, u > 0.6 ? C[1] : C[2]);
  }
  p.circle(0, 0, 4.2, C[2]);
  p.circle(0, 0.4, 3 + Math.sin(ph) * 0.3, C[3]);
  p.circle(0, 0.8, 1.6, WHITE);
  p.px(Math.sin(ph * 2) * 3, -14 - Math.cos(ph) * 1.5, C[2]);
  p.glow(0, -1, 9, C[1], 0.45 + 0.1 * Math.sin(ph));
}
