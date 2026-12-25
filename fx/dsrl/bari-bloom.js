// 바리의 서천꽃: 다섯 장 꽃잎(끝이 살짝 갈라진 넓은 꽃잎)이 소용돌이치며 피어나 꽃술이 빛나고, 꽃잎이 한 장씩 빛가루가 되어 흩어진다. 0.6초.
// 색 변형: 뼈살이(흰)·살살이(분홍)·피살이(붉은)·숨살이(푸른) — variants-bari.json
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bari bloom", desc: "A sacred western-heaven flower: five broad notched petals swirl open around a shining heart, then each petal dissolves into drifting motes of light.",
  tags: ["dsrl", "dokkaebi", "flower", "holy", "one-shot"],
  size: [140, 140], density: 2, origin: [70, 70], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1838", "#d04a7a", "#ff96b8", "#ffdce8", "#ffffff"], gold: ["#c87a18", "#ffc84a", "#fff2b8"], seed: 3 },
};
function petal(p, th, d, L, W, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th), x0 = cx * d, y0 = cy * d, M = L + W + 2;
  p.each(x0 - M, y0 - M, x0 + M, y0 + M, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x0, dy = ly + 0.5 - y0, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / W;
    if (u < 0 || u > 1.02) return;
    const half = Math.pow(Math.sin(Math.PI * Math.min(1, Math.pow(u, 1.25) * 0.9 + 0.04)), 0.6);
    const q = Math.abs(v) / Math.max(half, 0.01);
    if (q > 1 || u > 1 - 0.13 * Math.max(0, 1 - Math.abs(v) * 3.2)) return;             // 끝이 살짝 갈라진다
    const vein = Math.abs(v) < 0.07 || Math.abs(Math.abs(v) - u * 0.42) < 0.05;
    p.blendPx(sx, sy, q > 0.86 || u > 0.94 ? C[1] : u < 0.22 ? C[1] : vein ? C[3] : u > 0.66 ? C[3] : C[2], a);
  });
}
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), op = ease.outBack(clamp(k / 0.34)), out = clamp((k - 0.46) / 0.5), fade = 1 - out * out;
  for (let i = 0; i < 5; i++) {
    const a = i * Math.PI * 2 / 5 - Math.PI / 2 + (1 - op) * 1.6 + k * 0.25;
    const lag = clamp(out * 1.5 - i * 0.1), f = 1 - lag;
    if (f > 0.03) petal(p, a, 2 + lag * 9, 21 * op * (1 - 0.25 * lag), 10.5 * op * (1 - 0.35 * lag), C, f);
  }
  // 꽃술: 금빛 실 다섯 가닥씩과 흰 심지
  for (let i = 0; i < 15; i++) {
    const a = i * Math.PI * 2 / 15 + k, L = (6 + (i % 3) * 1.6) * op;
    for (let j = 2; j < L; j += 0.5) p.blend(Math.cos(a) * j, Math.sin(a) * j, G[1], 0.85 * fade);
    p.disc(Math.cos(a) * L, Math.sin(a) * L, 0.9, G[2], fade);
  }
  p.disc(0, 0, 3.2 * op, G[2], fade); p.disc(0, 0, 1.9 * op, WHITE, fade);
  // 빛가루
  for (let i = 0; i < 30; i++) {
    const a = R.range(0, Math.PI * 2), d0 = R.range(6, 20), s = clamp((k - R.range(0.25, 0.55)) / 0.42);
    if (s <= 0 || s >= 1) continue;
    const d = d0 + 14 * ease.outCubic(s), x = Math.cos(a + s * 0.7) * d, y = Math.sin(a + s * 0.7) * d - 5 * s;
    p.disc(x, y, 1.5 * (1 - s) + 0.3, i % 3 ? C[3] : G[1], 1 - s);
  }
  const f = 1 - clamp(k / 0.2);
  if (f > 0) p.disc(0, 0, 8 * f + 1, WHITE, f);
}
