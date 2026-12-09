// 적 격파: 흰 섬광, 빠르게 퍼지는 고리, 감속하는 불꽃 조각, 식어 가는 불덩이. 공중 이펙트라 바닥이 없다.
import { Lights, Rng, fit, ease, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL pop",
  desc: "Airborne enemy pop: white flash, a ring snapping out, sparks that brake and wink out, fire puffs cooling.",
  tags: ["dsrl", "explosion", "one-shot"],
  size: [64, 64], origin: [32, 32], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#7a1626", "#d8342c", "#ff8a2a", "#ffd24a", "#fff3b0", "#ffffff"], seed: 5 },
};

export function create(o) {
  const C = fit(o.palette, 7), R = new Rng(o.seed), lights = new Lights();
  lights.add(0, 0, 26, C[4], 0.8, 0.3);
  const sparks = Array.from({ length: 11 }, (_, i) => {
    const a = (i / 11) * TAU + R.range(-0.25, 0.25);
    return { x: 0, y: 0, a, sp: R.range(120, 230), life: R.range(0.25, 0.44), px: 0, py: 0 };
  });
  const puffs = Array.from({ length: 6 }, () => {
    const a = R.range(0, TAU), d = R.range(2, 7);
    return { x: Math.cos(a) * d, y: Math.sin(a) * d, vx: Math.cos(a) * R.range(10, 26), vy: Math.sin(a) * R.range(10, 26), r: R.range(3.5, 6), life: R.range(0.26, 0.42), d: R.range(0, 0.05) };
  });
  let t = 0;
  return {
    update(dt) {
      t += dt;
      for (const s of sparks) {
        s.px = s.x; s.py = s.y;
        s.sp -= s.sp * 7 * dt;
        s.x += Math.cos(s.a) * s.sp * dt; s.y += Math.sin(s.a) * s.sp * dt;
      }
      lights.update(dt);
    },
    draw(p) {
      for (const f of puffs) {
        const a = t - f.d;
        if (a < 0 || a > f.life) continue;
        const k = a / f.life, x = f.x + f.vx * a, y = f.y + f.vy * a, r = f.r * (1 - k * 0.75);
        p.circle(x, y, r, k < 0.3 ? C[4] : k < 0.6 ? C[3] : k < 0.85 ? C[2] : C[1]);
        if (k < 0.5) p.circle(x - 0.5, y - 0.5, r * 0.5, k < 0.25 ? C[6] : C[5]);
      }
      const u = t / 0.26;
      if (u < 1) {
        const r = 3 + 21 * ease.outExpo(u);
        p.ring(0, 0, r, u < 0.4 ? 2 : 1, u < 0.3 ? WHITE : C[5], 1.4 - u * 1.3);
        p.glowRing(0, 0, r, 4, C[3], 0.4 * (1 - u));
      }
      for (const s of sparks) {
        if (t > s.life) continue;
        const k = 1 - t / s.life;
        p.line(s.px, s.py, s.x, s.y, k > 0.5 ? C[6] : C[4], Math.min(1, k * 2));
        p.px(s.x, s.y, k > 0.4 ? WHITE : C[4]);
        p.light(s.x, s.y, C[3], 0.4 * k);
      }
      if (t < 0.07) p.circle(0, 0, 8 * (1 - t / 0.07) + 2, WHITE);
      lights.draw(p);
    },
  };
}
