// 탄 명중: 작은 반짝임과 짧은 불티 네 개.
import { Rng, fit, sparkle, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL hit", desc: "A tiny hit glint with four short sparks.", tags: ["dsrl", "impact", "one-shot"],
  size: [24, 24], origin: [12, 12], duration: 0.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a1626", "#ff6a5a", "#ffd0c0", "#ffffff"], seed: 2 },
};

export function create(o) {
  const C = fit(o.palette, 4), R = new Rng(o.seed);
  const sp = Array.from({ length: 4 }, (_, i) => ({ a: (i / 4) * TAU + R.range(0.2, 1.1), v: R.range(40, 75) }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = 1 - t / 0.2;
      if (t < 0.1) sparkle(p, 0, 0, 5 * (1 - t / 0.1) + 1, WHITE, C[2]);
      for (const s of sp) {
        const d = s.v * t * (1 - t * 2), x = Math.cos(s.a) * d, y = Math.sin(s.a) * d;
        if (k > 0.1) p.px(x, y, k > 0.5 ? C[2] : C[1]);
      }
      p.glow(0, 0, 7, C[1], 0.5 * k);
    },
  };
}
