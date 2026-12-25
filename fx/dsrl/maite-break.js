// 마이트(스핑크스 판관): 판결이 끝난 석판이 부서져 내린다 (0.7초). 흰 섬광 테 → 모래색 돌 조각이 사방으로 튀었다 떨어지고,
// 모래 먼지가 일어 흘러내리며, 금빛 불티 몇이 튄다. (석판 반 크기 hw·hh)
// 색: palette(돌, 어두운 → 밝은), accent(금)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite tablet break", desc: "A stone tablet shatters: a white flash outline, sandstone chunks burst out and fall with gravity, sand dust pours down, a few gold sparks.",
  tags: ["dsrl", "desert", "debris", "one-shot"],
  size: [128, 144], density: 2, origin: [64, 60], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#3a2410", "#6a4a28", "#a07a48", "#c8a070", "#ecd4a0"],
    accent: ["#8a6410", "#ffd24a", "#fff4c4"], hw: 12, hh: 15, seed: 5,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 3), D = meta.duration;
  if (t >= D * 0.98) return;
  const R = new Rng(o.seed), hw = o.hw, hh = o.hh;
  // 섬광 테
  if (t < 0.1) {
    const f = 1 - t / 0.1, g = 1 + 3 * (1 - f);
    for (let x = -hw - g; x <= hw + g; x++) { p.blend(x, -hh - g, WHITE, f); p.blend(x, hh + g, WHITE, f); }
    for (let y = -hh - g; y <= hh + g; y++) { p.blend(-hw - g, y, WHITE, f); p.blend(hw + g, y, WHITE, f); }
  }
  // 돌 조각
  for (let i = 0; i < 18; i++) {
    const x0 = R.range(-hw, hw), y0 = R.range(-hh, hh), vx = x0 * R.range(2.5, 5) + R.range(-12, 12), vy = R.range(-50, -10) + y0 * 1.5;
    const sz = R.range(1.2, 3.2), life = R.range(0.45, 0.68), col = C[R.int(1, 4)];
    const u = t / life;
    if (u >= 1) continue;
    const x = x0 + vx * t, y = y0 + vy * t + 210 * t * t;
    const a = 1 - ease.inQuad(u);
    const s = Math.max(1, Math.round(sz * (1 - u * 0.4)));
    p.rect(Math.round(x - s / 2), Math.round(y - s / 2), s, s, col, a);
    p.blend(Math.round(x - s / 2), Math.round(y - s / 2), C[4], a * 0.8);
    p.blend(Math.round(x + s / 2), Math.round(y + s / 2), C[0], a * 0.7);
  }
  // 모래 먼지: 아래로 흘러내리며 퍼진다
  for (let i = 0; i < 12; i++) {
    const x0 = R.range(-hw, hw), d = R.range(0, 0.15), life = R.range(0.4, 0.55), r = R.range(2.5, 5);
    const u = clamp((t - d) / life);
    if (u <= 0 || u >= 1) continue;
    const x = x0 * (1 + 0.6 * u), y = hh * 0.3 + 26 * ease.outQuad(u);
    p.disc(x, y, r * (0.6 + 0.8 * u), C[3], 0.28 * (1 - u));
  }
  // 금빛 불티
  for (let i = 0; i < 8; i++) {
    const a = R.range(-Math.PI, 0), sp = R.range(30, 55), life = R.range(0.3, 0.5);
    const u = clamp(t / life);
    if (u >= 1) continue;
    const x = Math.cos(a) * sp * t * 1.4, y = -4 + Math.sin(a) * sp * t + 60 * t * t;
    p.blend(x, y, u < 0.3 ? A[2] : A[1], 1 - u);
    p.blend(x - Math.cos(a), y - Math.sin(a), A[0], 0.6 * (1 - u));
  }
}
