// 용 가르기: 하늘에서 내리그은 은빛 일격이 땅에 닿는 순간. 세로 칼날 섬광이 서고, 바람 칼날이 양옆으로 찢기며 뻗고, 갈라진 파문과 잎이 흩어진다. 0.7초. 원점은 가운데.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde cleave", desc: "A dragon-splitting stroke lands: vertical white blade-flash, jagged wind blades ripped outward to both sides, a shock ring split in two halves drifting apart, silver leaves.",
  tags: ["dsrl", "dragon", "slash", "impact", "one-shot"], size: [320, 320], density: 2, origin: [160, 180], duration: 0.7, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#0a2a24", "#1a8a66", "#58ecb0", "#d4fff0", "#ffffff"], seed: 7 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.96) return;
  const g = ease.outCubic(clamp(k / 0.3)), out = clamp((k - 0.22) / 0.74), B = [];
  for (let i = 0; i < 14; i++) {   // 바람 칼날: 좌우로 몰려 뻗는다
    const s = i % 2 ? 1 : -1, a = (s > 0 ? 0 : Math.PI) + s * (((i >> 1) - 3) * 0.33 + R.range(-0.1, 0.1)) , L = R.range(38, 74) * (1 - Math.abs((i >> 1) - 3) * 0.1);
    B.push({ c: Math.cos(a), s: Math.sin(a), L: L * g, L0: L * out * 0.8, w: R.range(4, 7.5) * (1 - out) ** 0.6, b: s * R.range(0.002, 0.007) });
  }
  const RR = 16 + 44 * ease.outCubic(k), rw = 6 * (1 - k) ** 1.5, gap = 3 + 9 * k;
  p.each(-78, -88, 78, 68, (x, y, sx, sy) => {
    const wv = (8 * (1 - out) ** 1.5) * clamp(1 - Math.abs(y + 10) / 76) ** 0.6, dv = Math.abs(x);
    if (dv < wv) { p.blendPx(sx, sy, dv < wv * 0.55 ? C[4] : C[3], 1); return; }
    for (const b of B) {
      const u = x * b.c + y * b.s; if (u < b.L0 + 2 || u > b.L) continue;
      const v = -x * b.s + y * b.c - b.b * u * u, q = (u - b.L0) / Math.max(1, b.L - b.L0), w = b.w * Math.min(1, q * 4) * (1 - q) ** 0.8, d = Math.abs(v);
      if (d < w) { p.blendPx(sx, sy, d < w * 0.4 ? C[4] : v < 0 ? C[3] : C[2], 1); return; }
      if (d < w + 2.5) p.blendPx(sx, sy, C[1], (1 - (d - w) / 2.5) * 0.4);
    }
    const X = dv - gap; if (X > 0) {   // 반으로 갈라진 파문
      const d = Math.abs(Math.hypot(X, y * 1.35) - RR);
      if (d < rw) p.blendPx(sx, sy, d < rw * 0.4 ? C[3] : C[2], 0.9); else if (d < rw + 5) p.blendPx(sx, sy, C[1], (1 - (d - rw) / 5) * 0.45 * (1 - k));
    }
    if (dv < wv + 8) p.blendPx(sx, sy, C[2], (1 - (dv - wv) / 8) ** 2 * 0.5 * (1 - out) * clamp(1.4 - Math.abs(y + 10) / 60));
  });
  for (let i = 0; i < 34; i++) {
    const a = R.range(0, TAU), s = clamp((k - R.range(0.05, 0.2)) / R.range(0.5, 0.75)), d = 10 + R.range(20, 60) * ease.outCubic(s), z = R.range(2.4, 4.6) * (1 - s), q = a + s * 7; if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a + s * 1.2) * d, y = Math.sin(a + s * 1.2) * d * 0.9 - 6;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[2] : C[3]);
  }
}
