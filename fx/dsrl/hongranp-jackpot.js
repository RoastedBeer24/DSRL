// 홍란 버스트 끝 '대박!': 판돈 큰 엽전이 내리꽂힌 자리. 흰 원판이 번쩍, 금빛 충격 고리 두 겹과 붉은 고리가 퍼지고,
// 금빛 빛살 열둘이 뻗었다 줄어들며, 엽전 스무 닢이 사방으로 튀어 돌며 떨어지고, 붉은 불티가 흩날린다. 0.8초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran jackpot", desc: "The jackpot slam: a white disc flashes, two gold shock rings and a red ring spread, twelve gold rays shoot out and retract, twenty coins spray out spinning and fall, red embers scatter.",
  tags: ["dsrl", "dokkaebi", "coin", "explosion", "one-shot"],
  size: [256, 256], density: 2, origin: [128, 128], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a1a3a", "#e0483e", "#a86a14", "#ffc44a", "#fff0a8"], seed: 21 },
};

const RING = (p, R, th, c, a) => p.each(-R - 2, -R - 2, R + 2, R + 2, (x, y, px, py) => {
  const d = Math.abs(Math.hypot(x + 0.5, y + 0.5) - R); if (d < th) p.blendPx(px, py, c, a * (1 - d / th * 0.5));
});

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 번쩍이는 원판
  if (k < 0.12) { const q = k / 0.12; p.disc(0, 0, 8 + 10 * ease.outQuad(q), q < 0.5 ? WHITE : C[4], 1 - q * q); }
  // 빛살
  const rl = 50 * Math.sin(Math.PI * clamp(k / 0.55));
  if (rl > 1) for (let i = 0; i < 12; i++) {
    const a = i * TAU / 12 + 0.13, L = rl * (i % 2 ? 0.7 : 1);
    for (let s = 6; s < L; s += 0.6) {
      const v = s / L, wv = 1.6 * (1 - v);
      for (let j = -wv; j <= wv; j += 0.6) p.blend(Math.cos(a) * s - Math.sin(a) * j, Math.sin(a) * s + Math.cos(a) * j, v < 0.4 ? C[4] : C[3], 0.85 * (1 - v) * (1 - k));
    }
  }
  // 충격 고리
  for (let j = 0; j < 3; j++) {
    const q = clamp((k - j * 0.08) / 0.7); if (q <= 0 || q >= 1) continue;
    RING(p, 8 + 52 * ease.outCubic(q), 2.2 * (1 - q) + 0.6, j === 2 ? C[1] : q < 0.12 ? WHITE : j ? C[4] : C[3], 1 - q * q);
  }
  // 엽전: 사방으로 튀어 돌며 떨어진다
  for (let i = 0; i < 20; i++) {
    const a = R.range(0, TAU), v = R.range(26, 50), life = R.range(0.7, 1.0), u = clamp(k / life);
    if (u >= 1) continue;
    const d = 6 + v * ease.outQuad(u), cx = Math.cos(a) * d, cy = Math.sin(a) * d - 14 * Math.sin(u * Math.PI) + 18 * u * u;
    const w = Math.max(0.2, Math.abs(Math.cos(u * 14 + i)));
    p.each(cx - 3, cy - 3, cx + 3, cy + 3, (x, y, sx, sy) => {
      const xx = (x + 0.5 - cx) / w, yy = y + 0.5 - cy, dd = Math.hypot(xx, yy);
      if (dd > 2.4) return;
      if (w > 0.5 && Math.abs(xx) < 0.7 && Math.abs(yy) < 0.7) return;
      p.blendPx(sx, sy, dd > 1.6 ? C[2] : w < 0.4 ? WHITE : C[3], 1 - u * u);
    });
  }
  // 붉은 불티
  for (let i = 0; i < 16; i++) {
    const a = R.range(0, TAU), v = R.range(30, 60), life = R.range(0.5, 0.9), u = clamp(k / life);
    if (u >= 1) continue;
    const d = 8 + v * ease.outCubic(u);
    p.blend(Math.cos(a) * d, Math.sin(a) * d, u < 0.3 ? C[4] : C[1], 1 - u);
  }
}
