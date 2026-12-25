// 실바(플레이어) 꽃씨가 맞은 자리: 흰 번쩍임과 함께 꽃잎 다섯 장이 돌며 흩어지고, 금빛 꽃가루 고리가 퍼진다. 0.35초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva seed pop", desc: "A blossom hit: a white flick, five pink petals spin outward and fall away, a ring of gold pollen puffs out.",
  tags: ["dsrl", "forest", "flower", "impact", "one-shot"],
  size: [64, 64], density: 2, origin: [32, 32], duration: 0.38, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], gold: ["#c86a10", "#ffb040", "#ffe8a0"], seed: 3 },
};

function petal(p, x, y, th, L, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th);
  p.each(x - L - 1, y - L - 1, x + L + 1, y + L + 1, (lx, ly, sx, sy) => {
    const dx = lx + 0.5 - x, dy = ly + 0.5 - y, u = (dx * cx + dy * cy) / L, v = (-dx * cy + dy * cx) / (L * 0.5);
    const d = u * u + v * v;
    if (d > 1) return;
    p.blendPx(sx, sy, v < -0.2 ? C[3] : d > 0.6 ? C[1] : C[2], a);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 3), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (k < 0.25) { const u = k / 0.25; p.disc(0, 0, 4.5 * (1 - u) + 1, (d) => (d < 0.5 ? WHITE : C[3]), 1 - u); }
  // 꽃가루 고리
  const rr = 3 + 11 * ease.outCubic(clamp(k / 0.7));
  for (let i = 0; i < 14; i++) {
    const a = i * Math.PI * 2 / 14 + R.range(-0.15, 0.15);
    p.blend(Math.cos(a) * rr, Math.sin(a) * rr, k < 0.35 ? WHITE : G[i % 2 + 1], 1 - ease.inQuad(clamp(k / 0.85)));
  }
  // 꽃잎
  for (let i = 0; i < 5; i++) {
    const a = i * Math.PI * 2 / 5 + R.range(-0.3, 0.3), s = ease.outCubic(clamp(k / 0.9)), d = 2 + R.range(8, 12) * s;
    petal(p, Math.cos(a) * d, Math.sin(a) * d + 4 * k * k, a + k * 9 + i, 3.0 * (1 - 0.35 * k), C, 1 - ease.inQuad(clamp((k - 0.25) / 0.72)));
  }
}
