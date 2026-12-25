// 리라가 거품을 타고 내려앉을 때 거품이 터진다: 하얀 테가 번쩍 퍼지고, 무지갯빛 거품 막 조각이 호를 그리며 흩어지고,
// 물방울이 사방으로 튀었다 떨어지며, 작은 거품 몇 개가 떠올라 톡 터진다. 바닥에는 물결 고리 두 겹이 퍼진다. 0.55초.
import { fit, ease, WHITE, Rng, clamp, mix, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra bubble splash", desc: "A big bubble bursts on landing: a white rim flashes outward, iridescent film shards fly off in arcs, water droplets spray and fall, a few small bubbles drift up and pop, two ripple rings spread on the ground.",
  tags: ["dsrl", "water", "impact", "one-shot"],
  size: [160, 160], density: 2, origin: [80, 80], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6af0ff", "#ff8ad2", "#b89aff", "#2a8ad0"], seed: 9 },
};

const RING = (p, R, th, c, a, sq = 1) => p.each(-R - 2, -R * sq - 2, R + 2, R * sq + 2, (x, y, px, py) => {
  const d = Math.hypot(x + 0.5, (y + 0.5) / sq); if (Math.abs(d - R) < th) p.blendPx(px, py, c, a);
});

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 바닥 물결 두 겹 (납작한 고리)
  for (let j = 0; j < 2; j++) {
    const q = clamp((k - j * 0.18) / 0.8); if (q <= 0 || q >= 1) continue;
    RING(p, 8 + 26 * ease.outCubic(q), 0.75, j ? C[2] : C[0], 0.95 * (1 - q * q), 0.55);
  }
  // 번쩍이는 테
  if (k < 0.3) { const q = k / 0.3; RING(p, 16 + 12 * ease.outQuart(q), 0.9 * (1 - q) + 0.45, q < 0.35 ? WHITE : C[0], 1 - q); }
  if (k < 0.08) RING(p, 13, 0.6, C[1], 0.9);
  // 거품 막 조각: 짧은 무지개 호가 돌며 날아간다
  for (let i = 0; i < 10; i++) {
    const a = i * TAU / 10 + R.range(-0.2, 0.2), v = R.range(18, 28), life = R.range(0.55, 0.85);
    const q = clamp(k / life); if (q >= 1) continue;
    const d = 16 + v * ease.outCubic(q), cx = Math.cos(a) * d, cy = Math.sin(a) * d + 6 * q * q;
    const col = mix(C[i % 3], C[(i + 1) % 3], 0.35), L = 4.5 * (1 - q * 0.6), sp = a + Math.PI / 2 + q * R.range(-4, 4);
    for (let s = -L; s <= L; s += 0.5) p.blend(cx + Math.cos(sp) * s, cy + Math.sin(sp) * s, Math.abs(s) < 0.8 && q < 0.4 ? WHITE : col, 1 - q * q);
  }
  // 물방울: 머리는 희고 꼬리는 짙은 물빛
  for (let i = 0; i < 22; i++) {
    const a = R.range(0, TAU), v = R.range(22, 44), life = R.range(0.4, 0.8);
    const q = clamp(k / life); if (q >= 1) continue;
    const d = 12 + v * ease.outQuad(q), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.8 - 10 * Math.sin(q * Math.PI) + 10 * q * q;
    p.blend(x, y, q < 0.3 ? WHITE : C[0], 1 - q * q);
    p.blend(x - Math.cos(a) * 1.1, y - Math.sin(a) * 1.1, C[0], 0.85 * (1 - q));
    p.blend(x - Math.cos(a) * 2.2, y - Math.sin(a) * 2.2, C[3], 0.6 * (1 - q));
  }
  // 작은 거품: 떠올라 끝에서 톡
  for (let i = 0; i < 5; i++) {
    const x0 = R.range(-18, 18), y0 = R.range(-6, 12), r = R.range(1.6, 2.8), pop = R.range(0.6, 0.9);
    const q = clamp((k - 0.12) / pop); if (q <= 0 || q >= 1) continue;
    const x = x0 + Math.sin(q * 9 + i) * 1.5, y = y0 - 18 * ease.outQuad(q);
    if (q > 0.9) { for (let j = 0; j < 4; j++) p.blend(x + Math.cos(j * 1.57) * (r + 1), y + Math.sin(j * 1.57) * (r + 1), WHITE, 0.8); continue; }
    p.each(x - r - 1, y - r - 1, x + r + 1, y + r + 1, (xx, yy, px, py) => { const dd = Math.hypot(xx + 0.5 - x, yy + 0.5 - y); if (Math.abs(dd - r) < 0.6) p.blendPx(px, py, C[i % 3], 0.9); else if (dd < r) p.blendPx(px, py, C[i % 3], 0.18); });
    p.blend(x - r * 0.4, y - r * 0.5, WHITE, 0.9);
  }
}
