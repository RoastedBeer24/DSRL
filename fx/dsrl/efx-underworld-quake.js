// 저승 등불 거리: 철퇴 충격 (야차가 내려칠 때). 하얀 타격 → 별 모양 균열이 사방으로 쩍 갈라지고,
// 돌 조각이 굴러 튀며 감속하고, 먼지 고리가 퍼진다. 0.6초. 색은 팔레트(어두운 금 → 밝은), 무작위는 시드로만.
import { fit, ease, WHITE, Rng, rng, clamp, bolt } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL underworld quake", desc: "A mace impact: a white strike, a star of cracks splitting outward, stone chips tumbling out and braking, a ring of dust spreading.",
  tags: ["dsrl", "impact", "crack", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a06", "#7a5418", "#e0a040", "#ffe0a0", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.08) {
    const f = 1 - t / 0.08;
    p.disc(0, 0, 5 + 3 * f, WHITE, 0.95);
    p.disc(0, 0, 9 + 2 * f, C[3], 0.4 * f);
    p.glow(0, 0, 18, C[3], 0.9 * f);
  }
  // 먼지 고리
  const u = clamp(t / 0.5);
  if (u < 1) {
    const rr = 4 + 18 * ease.outExpo(u);
    sring(p, rr, 2.2 * (1 - u) + 0.8, u < 0.15 ? WHITE : C[3], 0.55 * (1 - u) * (1 - u));
    sring(p, rr - 3, 2, C[1], 0.3 * (1 - u));
  }
  // 균열: 갈라져 나가 빛나다가 식는다
  const grow = ease.outExpo(clamp(t / 0.1)), cool = clamp((k - 0.3) / 0.65);
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.25, 0.25), L = R.range(12, 20);
    const pts = bolt(rng(o.seed, i), 0, 0, Math.cos(a) * L, Math.sin(a) * L, { jag: 0.22, depth: 3 });
    const n = pts.length, keep = Math.max(1, Math.floor(n * grow));
    for (let j = 1; j < keep; j++) {
      const q = j / n, c = cool < 0.3 ? (q < 0.4 ? WHITE : C[3]) : q < 0.3 ? C[3] : C[2];
      const [x0, y0] = pts[j - 1], [x1, y1] = pts[j];
      const L2 = Math.hypot(x1 - x0, y1 - y0), m = Math.ceil(L2 * 1.5);
      for (let s = 0; s <= m; s++) p.blend(x0 + (x1 - x0) * s / m, y0 + (y1 - y0) * s / m, c, (1 - cool) * (1 - q * 0.5));
    }
  }
  // 돌 조각: 굴러 튀며 감속
  for (let i = 0; i < 10; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(14, 24), life = R.range(0.45, 0.8), sz = R.chance(0.4) ? 2 : 1;
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d;
    const c = s < 0.25 ? C[4] : s < 0.5 ? C[3] : C[2];
    for (let yy = 0; yy < sz; yy++) for (let xx = 0; xx < sz; xx++) p.blend(x + xx, y + yy, c, 1 - s * s);
    p.light(x, y, C[2], 0.15 * (1 - s));
  }
}
