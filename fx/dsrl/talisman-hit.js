// 부적 명중: 주홍빛 섬광과 함께 종이가 흩어져 사라진다.
import { Rng, fit, sparkle, ease, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman hit", desc: "A talisman bursts on contact: a vermilion flash, a thin ring, paper scraps fluttering out.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [36, 36], origin: [18, 18], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a1626", "#e0344a", "#ff8a5a", "#ffd24a", "#fff3c8", "#ffffff"], seed: 6 },
};

export function create(o) {
  const C = fit(o.palette, 6), R = new Rng(o.seed);
  const scraps = Array.from({ length: 7 }, (_, i) => ({ a: (i / 7) * TAU + R.range(-0.3, 0.3), v: R.range(45, 95), w: R.range(0, TAU), c: i % 3 ? C[4] : C[1] }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = 1 - t / 0.3;
      const u = t / 0.2;
      if (u < 1) { const r = 2 + 9 * ease.outExpo(u); p.ring(0, 0, r, 1, u < 0.3 ? WHITE : C[2], 1.3 - u * 1.2); }
      for (const s of scraps) {
        const d = s.v * t * (1 - t * 1.4), x = Math.cos(s.a) * d, y = Math.sin(s.a) * d + t * t * 60;
        if (k < 0.15) continue;
        // 팔랑이는 종이: 위상에 따라 가로·세로로 뒤집힌다
        if (Math.sin(t * 40 + s.w) > 0) { p.px(x, y, s.c); p.px(x + 1, y, s.c); } else { p.px(x, y, s.c); p.px(x, y + 1, s.c); }
      }
      if (t < 0.09) sparkle(p, 0, 0, 6 * (1 - t / 0.09) + 1.5, WHITE, C[3]);
      p.glow(0, 0, 10, C[2], 0.6 * k);
    },
  };
}
