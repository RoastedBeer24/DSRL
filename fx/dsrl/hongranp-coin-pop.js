// 홍란 엽전이 맞았을 때: 흰 십자 반짝임이 번쩍 줄어들고, 금빛 테가 퍼지며, 작은 금 부스러기가 튄다. 0.3초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran coin pop", desc: "A coin hit: a white four-point glint flashes and shrinks, a thin gold ring spreads, tiny gold flecks spray out.",
  tags: ["dsrl", "dokkaebi", "coin", "impact", "one-shot"],
  size: [48, 48], density: 2, origin: [24, 24], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#a86a14", "#ffc44a", "#fff0a8"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 십자 반짝임
  const L = 9 * (1 - ease.inQuad(clamp(k / 0.6)));
  if (L > 0.6) {
    for (let s = -L; s <= L; s += 0.5) {
      const a = 1 - Math.abs(s) / (L + 0.5);
      const c = Math.abs(s) < L * 0.35 ? WHITE : C[2];
      p.blend(s, 0, c, a); p.blend(0, s, c, a);
    }
    p.disc(0, 0, 1.6 * (1 - k), WHITE, 1);
  }
  // 퍼지는 테
  const q = ease.outCubic(clamp(k / 0.7)), r = 2 + 7 * q;
  p.each(-r - 1, -r - 1, r + 1, r + 1, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x + 0.5, y + 0.5) - r);
    if (d < 0.7) p.blendPx(sx, sy, q < 0.4 ? C[2] : C[1], 0.9 * (1 - q));
  });
  // 금 부스러기
  for (let i = 0; i < 6; i++) {
    const a = i * TAU / 6 + R.range(-0.3, 0.3), v = R.range(6, 10), life = R.range(0.6, 1.0);
    const u = clamp(k / life); if (u >= 1) continue;
    const d = 2 + v * ease.outQuad(u);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 3 * u * u, u < 0.3 ? WHITE : C[1], 1 - u);
  }
}
