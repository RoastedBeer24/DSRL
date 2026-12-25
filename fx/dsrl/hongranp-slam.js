// 홍란 도약 '뚝딱!': 방망이가 내려찍힌 자리. 세로 흰 섬광이 번쩍하고, 납작한 금빛·붉은 충격 고리 두 겹이 바닥을 따라 퍼지며,
// 양옆으로 흙먼지 김이 밀려나고, 별 반짝임과 엽전 부스러기가 위로 튀었다 떨어진다. 0.5초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran club slam", desc: "A dokkaebi club slam on landing: a vertical white flash, two flat gold and red shock rings spread along the ground, dust puffs push sideways, star glints and coin flecks hop up and fall.",
  tags: ["dsrl", "dokkaebi", "impact", "one-shot"],
  size: [160, 104], density: 2, origin: [80, 64], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a1a3a", "#e0483e", "#ffc44a", "#fff0a8", "#8a6a9a"], seed: 11 },
};

const RING = (p, R, th, c, a, sq) => p.each(-R - 2, -R * sq - 2, R + 2, R * sq + 2, (x, y, px, py) => {
  const d = Math.hypot(x + 0.5, (y + 0.5) / sq); if (Math.abs(d - R) < th) p.blendPx(px, py, c, a);
});

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 충격 고리 (납작)
  for (let j = 0; j < 2; j++) {
    const q = clamp((k - j * 0.12) / 0.75); if (q <= 0 || q >= 1) continue;
    RING(p, 6 + 30 * ease.outCubic(q), 1.6 - 0.6 * q, j ? C[1] : (q < 0.3 ? WHITE : C[2]), 0.95 * (1 - q * q), 0.42);
  }
  // 세로 섬광
  if (k < 0.22) {
    const q = k / 0.22, hgt = 22 * (1 - q * 0.5), w = 2.2 * (1 - q);
    p.each(-3, -hgt, 3, 2, (x, y, sx, sy) => { if (Math.abs(x + 0.5) < w) p.blendPx(sx, sy, Math.abs(x + 0.5) < w * 0.5 ? WHITE : C[3], 1 - q); });
    p.disc(0, 0, 4 * (1 - q), WHITE, 1);
  }
  // 흙먼지 김: 양옆으로
  for (let i = 0; i < 8; i++) {
    const sd = i % 2 ? 1 : -1, q = ease.outCubic(clamp(k / 0.9)), x0 = sd * (6 + R.range(0, 6) + 20 * q * R.range(0.6, 1.1));
    const y0 = R.range(-2, 2) - 4 * q, r = (2 + R.range(0, 1.5)) * (0.7 + 0.8 * q), fade = 1 - ease.inQuad(clamp((k - 0.3) / 0.65));
    p.each(x0 - r - 1, y0 - r - 1, x0 + r + 1, y0 + r + 1, (x, y, sx, sy) => {
      const dd = Math.hypot(x + 0.5 - x0, y + 0.5 - y0) / r; if (dd <= 1) p.blendPx(sx, sy, dd < 0.5 ? C[4] : C[0], 0.6 * fade);
    });
  }
  // 별 반짝임과 엽전 부스러기: 위로 튀었다 떨어진다
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + R.range(-1.1, 1.1), v = R.range(18, 30), life = R.range(0.55, 0.95), u = clamp(k / life);
    if (u >= 1) continue;
    const x = Math.cos(a) * v * u, y = Math.sin(a) * v * u + 26 * u * u;
    if (i % 3 === 0) {
      const L = 2.5 * (1 - u) + 0.5;
      for (let s = -L; s <= L; s += 0.5) { p.blend(x + s, y, WHITE, 1 - u); p.blend(x, y + s, WHITE, 1 - u); }
    } else { p.blend(x, y, C[2], 1 - u * 0.7); p.blend(x + 1, y, C[3], 0.8 * (1 - u)); }
  }
}
