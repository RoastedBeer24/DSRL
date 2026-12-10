// 셀레스 방패가 탄을 막는 순간: 네 갈래 섬광이 번쩍이고 고리가 퍼지며 빛 조각이 튄다.
import { Rng, fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes shield hit", desc: "A block flash: a four-point star pops, a thin ring expands, gold chips fly off.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [28, 28], origin: [14, 14], duration: 0.27, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 5 },
};

export function create(o) {
  const C = fit(o.palette, 5), R = new Rng(o.seed), D = meta.duration;
  const chips = Array.from({ length: 6 }, (_, i) => ({ a: (i / 6) * TAU + R.range(-0.4, 0.4), v: R.range(45, 80) }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = t / D;
      if (k >= 0.96) return;
      // 고리
      if (k > 0.1 && k < 0.9) p.ring(0, 0, 3 + k * 10, 1, k < 0.4 ? C[3] : C[1], 1.15 - k * 1.1);
      // 네 갈래 섬광
      const L = k < 0.2 ? 4 + k * 30 : k < 0.75 ? 13 * (1 - k) : 0;
      for (let d = 0; d <= L; d++) {
        const c = d < L * 0.45 ? WHITE : d < L * 0.8 ? C[2] : C[1];
        p.px(d - 0.5, -0.5, c); p.px(-d - 0.5, -0.5, c); p.px(-0.5, d - 0.5, c); p.px(-0.5, -d - 0.5, c);
      }
      if (k < 0.35) p.rect(-2, -2, 3, 3, WHITE);
      // 빛 조각
      if (k < 0.9) for (const s of chips) {
        const d = 3 + s.v * t * (1 - k * 0.5);
        p.px(Math.cos(s.a) * d, Math.sin(s.a) * d, k < 0.5 ? C[3] : C[1]);
      }
      p.glow(0, 0, 10, C[2], 0.7 * (1 - k));
    },
  };
}
