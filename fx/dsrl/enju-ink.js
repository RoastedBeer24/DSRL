// 엔쥬(꼬마 염라 판관): 주묵(朱墨) 튀김 (0.7초). 판관필이 화면에 닿는 순간(획의 첫머리)과 글자가 풀려 흩어질 때.
// 0~0.08초 붓끝이 눌리는 흰 섬광 → 붉은 먹 덩어리가 철썩 번지고(가장자리 진홍, 속은 밝은 주홍, 윗면 반짝임),
// 방울이 사방으로 튀어 꼬리를 끌며 날다 둥글게 맺히고, 금빛 티끌이 몇 점 반짝인다. 덩어리는 말라 가며 줄고 테만 남았다 사라진다.
// 색: palette(먹, 어두운 → 밝은), accent(금 티끌)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL enju vermilion ink splat", desc: "A vermilion ink splat: a white press flash, a crimson blob splashing out with a bright core and sheen, droplets flung with tails, a few gold flecks, drying to a rim and fading.",
  tags: ["dsrl", "underworld", "liquid", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0408", "#7a0c16", "#d8202a", "#ff6a3a", "#ffd0a8"],
    accent: ["#6a4a10", "#ffd24a", "#fff4c4"], seed: 3,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 3), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 붓끝이 눌리는 섬광
  if (t < 0.08) { const f = 1 - t / 0.08; p.disc(0, 0, 3 + 5 * (1 - f), WHITE, 0.9 * f); }
  // 덩어리: 겹친 원 몇 개가 철썩 번진다. 마르면서(0.35~) 속이 줄고 테만 남는다
  const dry = ease.inQuad(clamp((k - 0.4) / 0.55));
  const blobs = [];
  for (let i = 0; i < 7; i++) {
    const a = R.range(0, Math.PI * 2), dist = i === 0 ? 0 : R.range(3, 9), r0 = i === 0 ? 6 : R.range(2.5, 4.5);
    const u = ease.outBack(clamp((t - i * 0.008) / 0.12));
    blobs.push([Math.cos(a) * dist * u, Math.sin(a) * dist * u, r0 * u]);
  }
  for (const [x, y, r] of blobs) if (r > 0.4) p.disc(x, y, r + 1, C[1], 0.95 * (1 - dry * 0.6));
  for (const [x, y, r] of blobs) if (r > 0.4) p.disc(x, y, r * (1 - dry * 0.85), C[2], 0.97 * (1 - dry * 0.5));
  for (const [x, y, r] of blobs) if (r > 1.2 && dry < 0.8) p.disc(x - r * 0.25, y - r * 0.3, r * 0.45 * (1 - dry), C[3], 0.9);
  if (dry < 0.6) { p.disc(-2, -2.5, 1.6 * (1 - dry), C[4], 0.95); p.blend(-3, -3, WHITE, 0.9 * (1 - dry)); }
  // 방울: 튀어 나가며 꼬리를 끌고, 느려지며 둥글게 맺힌다
  for (let i = 0; i < 16; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(14, 24), life = R.range(0.55, 0.95), r = R.range(0.7, 1.6);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 5 + sp * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 3 * s * s;
    const tail = 5 * (1 - ease.outCubic(s));
    for (let j = 0; j <= tail; j += 0.5) p.blend(x - Math.cos(a) * j, y - Math.sin(a) * j, C[2], 0.85 * (1 - j / (tail + 1)) * (1 - s));
    p.disc(x, y, r, C[2], 1 - s * 0.7);
    p.blend(x - 0.4, y - 0.4, s < 0.4 ? C[4] : C[3], 0.9 * (1 - s));
  }
  // 금빛 티끌: 몇 점이 반짝이며 떠오른다
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, Math.PI * 2), d0 = R.range(6, 14), st = R.range(0.05, 0.3);
    const s = clamp((k - st) / 0.5);
    if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a) * d0, y = Math.sin(a) * d0 - 8 * s;
    const tw = Math.sin(s * Math.PI * 3) > 0;
    p.blend(x, y, tw ? A[2] : A[1], 1 - s);
    if (tw && s < 0.6) { p.blend(x - 1, y, A[1], 0.6 * (1 - s)); p.blend(x + 1, y, A[1], 0.6 * (1 - s)); p.blend(x, y - 1, A[1], 0.6 * (1 - s)); p.blend(x, y + 1, A[1], 0.6 * (1 - s)); }
  }
}
