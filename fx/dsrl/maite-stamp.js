// 마이트(스핑크스 판관): 석주가 내리찍히는 순간 (0.5초). 원점이 바닥에 닿는 자리. 흰 섬광 → 납작한 모래 충격 고리,
// 바닥에 금빛 금이 방사로 갈라졌다 사라지고, 돌 부스러기와 모래 먼지가 튄다
// 색: palette(모래, 어두운 → 밝은), accent(금)
import { fit, ease, clamp, Rng, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite stone stamp", desc: "A stone pillar slams the sand: white flash, a flattened sand shock ring, gold cracks radiate on the floor and fade, stone grit and dust burst.",
  tags: ["dsrl", "desert", "impact", "one-shot"],
  size: [112, 88], density: 2, origin: [56, 48], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#3a2410", "#7a5a30", "#c8a070", "#ecd4a0", "#fff4dc"],
    accent: ["#8a6410", "#ffd24a", "#fff4c4"], seed: 4,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 3), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.06) p.ellipse(0, 0, 9, 5, WHITE, 0.85 * (1 - t / 0.06));
  // 금
  const ck = 1 - clamp((t - 0.15) / 0.3);
  if (ck > 0) for (let i = 0; i < 6; i++) {
    const a = i * TAU / 6 + R.range(-0.3, 0.3), L = R.range(8, 14) * ease.outQuad(clamp(t / 0.08));
    let x = 0, y = 0;
    for (let d = 0; d < L; d++) {
      x += Math.cos(a) + R.range(-0.4, 0.4); y += Math.sin(a) * 0.5;
      p.blend(x, y, d < 3 ? WHITE : A[1], 0.9 * ck);
    }
  }
  // 납작한 충격 고리
  const s = clamp(t / 0.35);
  if (s < 1) {
    const rx = 6 + 18 * ease.outCubic(s), ry = rx * 0.45;
    for (let i = 0; i < 40; i++) {
      const a = i * TAU / 40;
      p.blend(Math.cos(a) * rx, Math.sin(a) * ry, s < 0.3 ? C[4] : C[3], 0.85 * (1 - s));
      p.blend(Math.cos(a) * (rx - 1.5), Math.sin(a) * (ry - 0.8), C[2], 0.5 * (1 - s));
    }
  }
  // 돌 부스러기
  for (let i = 0; i < 12; i++) {
    const a = R.range(-Math.PI, 0), sp = R.range(30, 70), life = R.range(0.3, 0.45);
    const u = clamp(t / life);
    if (u >= 1) continue;
    const x = Math.cos(a) * sp * t * 1.3, y = Math.sin(a) * sp * t * 0.9 + 150 * t * t;
    p.rect(Math.round(x), Math.round(y), 2, 1, C[R.int(1, 3)], 1 - u);
  }
  // 모래 먼지
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, TAU), d = R.range(4, 9), life = R.range(0.35, 0.48);
    const u = clamp(t / life);
    if (u >= 1) continue;
    p.disc(Math.cos(a) * (d + 12 * u), Math.sin(a) * (d + 12 * u) * 0.4 - 4 * u, 3 + 3 * u, C[3], 0.3 * (1 - u));
  }
}
