// 여우불 집중 사격탄: 푸른 불꽃 화살이 꼬리를 끌며 날아간다. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL foxbolt", desc: "A small blue spirit-fire dart flying right with a tapering flame tail. Seamless loop.",
  tags: ["dsrl", "projectile", "loop"],
  size: [28, 12], origin: [20, 6], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  for (let d = 2; d <= 17; d += 0.5) {
    const u = (d - 2) / 15, w = 1.8 * (1 - u) + 0.2, y = Math.sin(ph + d * 0.7) * u * 1.4;
    const c = u < 0.25 ? C[3] : u < 0.6 ? C[2] : C[1];
    for (let v = -w; v <= w; v += 0.5) p.dot(-d, y + v, c, (1 - u) * 1.3);
  }
  p.circle(0, 0, 2.6, C[2]);
  p.circle(0.5, 0, 1.8, C[3]);
  p.rect(0, -1, 3, 2, WHITE);
  p.glow(0, 0, 6, C[1], 0.6);
  p.glowLine(-12, 0, 0, 0, 3, C[1], 0.4);
}
