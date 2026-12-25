// 별의 도서관 중간보스 문어 수인 '먹물': 먹물을 뿜는다. 앞쪽으로 검보랏빛 먹 덩어리가 철썩 튀어 번지고,
// 방울이 흩뿌려져 떨어지며, 가장자리에 보랏빛 윤기가 돈다. 오른쪽을 본다(게임이 쏘는 방향으로 돌린다). 0.8초.
import { fit, ease, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL library ink", desc: "An ink squirt facing right: a splat of dark violet ink bursting forward and spreading, droplets flung out and falling, a violet sheen on the rims.",
  tags: ["dsrl", "library", "liquid", "one-shot"],
  size: [160, 160], density: 2, origin: [28, 72], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06030c", "#1a0c30", "#4a2a7a", "#a080e0", "#f0e0ff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const fade = 1 - ease.inQuad(clamp((k - 0.45) / 0.5));
  // 먹 덩어리: 앞쪽으로 늘어난 덩어리 몇 개가 겹쳐 번진다 (테두리를 먼저 다 그리고 속을 채워 한 덩어리로 보이게)
  const blobs = [];
  for (let i = 0; i < 6; i++) {
    const a = R.range(-0.45, 0.45), dist = R.range(6, 22), r0 = R.range(3, 5.5), st = R.range(0, 0.1);
    const u = clamp((k - st) / 0.35);
    if (u <= 0) continue;
    const d = dist * ease.outQuart(u);
    blobs.push([Math.cos(a) * d, Math.sin(a) * d, r0 * (0.5 + 0.6 * ease.outCubic(u))]);
  }
  for (const [x, y, r] of blobs) p.disc(x, y, r + 1, C[2], 0.7 * fade);
  for (const [x, y, r] of blobs) p.disc(x, y, r, C[1], 0.97 * fade);
  for (const [x, y, r] of blobs) p.disc(x - r * 0.35, y - r * 0.35, r * 0.3, C[3], 0.55 * fade);
  // 방울: 흩뿌려져 늘어졌다 둥글게, 살짝 떨어진다
  for (let i = 0; i < 12; i++) {
    const a = R.range(-0.9, 0.9), sp = R.range(24, 46), life = R.range(0.6, 1);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 4 + sp * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 8 * s * s;
    const r = R.range(0.6, 1.5), tail = 3 * (1 - s);
    for (let j = 0; j <= tail; j += 0.5) p.blend(x - Math.cos(a) * j, y - Math.sin(a) * j, C[1], (1 - s) * (1 - j / (tail + 1)));
    p.disc(x, y, r, j => C[2], 1 - s * 0.8);
    p.blend(x - 0.5, y - 0.5, C[3], 0.8 * (1 - s));
  }
  if (k < 0.15) p.glow(6, 0, 12, C[3], 0.4 * (1 - k / 0.15));
}
