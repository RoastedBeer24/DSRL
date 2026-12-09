// 버스트 '구미' 발동: 흰 섬광, 발밑에서 터져 나가는 고리 두 겹, 위쪽 부채꼴로 뻗는 아홉 갈래 빛줄기.
import { Lights, Rng, fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL burst", desc: "Nine-tails burst cast: white flash, two rings, nine rays fanning upward.",
  tags: ["dsrl", "burst", "one-shot"],
  size: [200, 212], origin: [100, 120], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff", "#ff7aa8"], seed: 4 },
};

export function create(o) {
  const C = fit(o.palette, 6), R = new Rng(o.seed), lights = new Lights();
  lights.add(0, 0, 80, C[2], 0.9, 0.5);
  const motes = Array.from({ length: 22 }, () => ({ a: R.range(-Math.PI, 0), sp: R.range(60, 190), life: R.range(0.3, 0.65), c: R.range(0, 1) < 0.25 ? C[5] : C[3] }));
  let t = 0;
  return {
    update(dt) { t += dt; lights.update(dt); },
    draw(p) {
      for (let i = 0; i < 9; i++) {
        const a = -Math.PI / 2 + (i - 4) * 0.36, u = t / 0.42;
        if (u >= 1) break;
        const L = 110 * ease.outCubic(u), s = Math.max(0, L - 46 * (1 - u) - 60 * u * u);
        p.beam(Math.cos(a) * s, Math.sin(a) * s, Math.cos(a) * L, Math.sin(a) * L, 2.6 * (1 - u) + 0.5, u < 0.3 ? C[4] : C[3], 1.3 - u);
        p.glowLine(Math.cos(a) * s, Math.sin(a) * s, Math.cos(a) * L, Math.sin(a) * L, 5, C[1], 0.5 * (1 - u));
      }
      for (const [d, dur, R1, w, c] of [[0, 0.4, 84, 2, C[3]], [0.08, 0.5, 64, 1, C[5]]]) {
        const u = (t - d) / dur;
        if (u < 0 || u >= 1) continue;
        const r = 6 + R1 * ease.outExpo(u);
        p.ring(0, 0, r, u < 0.35 ? w + 1 : w, u < 0.2 ? WHITE : c, 1.4 - u * 1.35);
        p.glowRing(0, 0, r, 6, C[1], 0.4 * (1 - u));
      }
      for (const m of motes) {
        if (t > m.life) continue;
        const k = 1 - t / m.life, d = m.sp * t * (1 - t * 0.6);
        p.px(Math.cos(m.a) * d, Math.sin(m.a) * d, k > 0.5 ? WHITE : m.c);
        p.light(Math.cos(m.a) * d, Math.sin(m.a) * d, C[1], 0.35 * k);
      }
      if (t < 0.09) p.circle(0, 0, 22 * (1 - t / 0.09) + 5, WHITE);
      lights.draw(p);
    },
  };
}
