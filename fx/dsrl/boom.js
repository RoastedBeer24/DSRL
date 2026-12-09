// 보스 격파: 여러 번 터지는 불덩이, 큰 고리 두 겹, 멀리 날아가는 불티, 옅은 연기.
import { Lights, Rng, fit, ease, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL boom", desc: "Boss kill: staggered fire bursts, two big rings, far sparks, thin smoke.",
  tags: ["dsrl", "explosion", "one-shot"],
  size: [152, 152], origin: [76, 76], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#7a1626", "#d8342c", "#ff8a2a", "#ffd24a", "#fff3b0", "#ffffff"], seed: 9 },
};

export function create(o) {
  const C = fit(o.palette, 7), R = new Rng(o.seed), lights = new Lights();
  lights.add(0, 0, 60, C[4], 0.9, 0.6);
  const blasts = Array.from({ length: 9 }, (_, i) => {
    const a = R.range(0, TAU), d = i === 0 ? 0 : R.range(8, 34);
    return { x: Math.cos(a) * d, y: Math.sin(a) * d, d: i === 0 ? 0 : R.range(0.03, 0.5), r: i === 0 ? 20 : R.range(8, 15), life: R.range(0.3, 0.5) };
  });
  const sparks = Array.from({ length: 30 }, (_, i) => {
    const a = (i / 30) * TAU + R.range(-0.2, 0.2);
    return { x: 0, y: 0, px: 0, py: 0, a, sp: R.range(150, 420), life: R.range(0.4, 1.0) };
  });
  const smoke = Array.from({ length: 10 }, () => {
    const a = R.range(0, TAU), d = R.range(6, 30);
    return { x: Math.cos(a) * d, y: Math.sin(a) * d, vx: Math.cos(a) * 14, vy: Math.sin(a) * 14 - 8, r: R.range(7, 12), d: R.range(0.15, 0.5), life: R.range(0.45, 0.65) };
  });
  let t = 0;
  return {
    update(dt) {
      t += dt;
      for (const s of sparks) {
        s.px = s.x; s.py = s.y; s.sp -= s.sp * 5 * dt;
        s.x += Math.cos(s.a) * s.sp * dt; s.y += Math.sin(s.a) * s.sp * dt;
      }
      lights.update(dt);
    },
    draw(p) {
      for (const m of smoke) {
        const a = t - m.d;
        if (a < 0 || a > m.life) continue;
        const k = a / m.life;
        p.disc(m.x + m.vx * a, m.y + m.vy * a, m.r * (0.6 + k * 0.6), C[0], 0.5 * (1 - k));
      }
      for (const b of blasts) {
        const a = t - b.d;
        if (a < 0 || a > b.life) continue;
        const k = a / b.life, r = b.r * (k < 0.2 ? 0.5 + k * 2.5 : 1 - (k - 0.2) * 0.9);
        p.circle(b.x, b.y, r, k < 0.25 ? C[4] : k < 0.55 ? C[3] : k < 0.8 ? C[2] : C[1]);
        if (k < 0.55) p.circle(b.x - 1, b.y - 1, r * 0.55, k < 0.2 ? C[6] : C[5]);
        if (k < 0.5) p.glow(b.x, b.y, r * 2.2, C[3], 0.5 * (1 - k * 2));
      }
      for (const [d, dur, R1, w] of [[0, 0.45, 62, 2], [0.12, 0.55, 46, 1]]) {
        const u = (t - d) / dur;
        if (u < 0 || u >= 1) continue;
        const r = 5 + R1 * ease.outExpo(u);
        p.ring(0, 0, r, u < 0.35 ? w + 1 : w, u < 0.25 ? WHITE : C[5], 1.4 - u * 1.35);
        p.glowRing(0, 0, r, 6, C[3], 0.45 * (1 - u));
      }
      for (const s of sparks) {
        if (t > s.life) continue;
        const k = 1 - t / s.life;
        p.line(s.px, s.py, s.x, s.y, k > 0.5 ? C[6] : C[4], Math.min(1, k * 2));
        if (k > 0.25 || Math.sin(t * 50 + s.a * 7) > 0) p.px(s.x, s.y, k > 0.4 ? WHITE : C[4]);
        p.light(s.x, s.y, C[3], 0.4 * k);
      }
      if (t < 0.1) p.circle(0, 0, 26 * (1 - t / 0.1) + 6, WHITE);
      lights.draw(p);
    },
  };
}
