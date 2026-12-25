// 쿠로하의 먹물이 적에게 맞아 철퍽 튈 때. 맞은 자리에서 먹이 왕관처럼 튀어 오르고(앞쪽으로 더),
// 가는 먹 줄기와 방울이 흩뿌려져 늘어졌다 떨어지며, 가운데 먹 얼룩은 번지면서 엷어져 보랏빛 테만 남았다 마른다.
// 검은 먹이 어두운 하늘에서도 읽히도록 덩어리마다 보랏빛 윤기와 붉은 테가 돈다. 0.6초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL kuroha ink splat", desc: "An ink glob splats: a crown of ink bursts out, thin streaks and droplets fling, stretch and fall, the stain spreads and thins to a violet rim and dries.",
  tags: ["dsrl", "liquid", "impact", "one-shot"],
  size: [112, 112], density: 2, origin: [52, 56], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#07040b", "#1c1028", "#5a3a8a", "#c8a8ff", "#ff4a6a"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.04) { p.disc(0, 0, 2.5, WHITE, 1); p.disc(0, 0, 5, C[3], 0.5); }
  // 얼룩: 커지며 엷어진다. 테두리(보라)를 먼저, 속(먹)을 나중에 칠해 한 덩어리로
  const grow = ease.outQuart(clamp(k / 0.25)), thin = clamp((k - 0.15) / 0.75);
  const blobs = [[0, 0, 2 + 3.5 * grow]];
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * 6.28 + R.range(-0.3, 0.3), dist = R.range(3.5, 7.5) * (Math.cos(a) > 0 ? 1.3 : 0.9), r0 = R.range(1.4, 2.4);
    blobs.push([Math.cos(a) * dist * grow, Math.sin(a) * dist * grow, r0 * grow]);
  }
  const ink = 0.95 * (1 - ease.inQuad(thin)), rim = 0.8 * (1 - thin * thin);
  // 한 덩어리의 테: 덩어리들의 합집합 바깥 한 칸만 보랏빛
  p.each(-16, -16, 16, 16, (x, y, sx, sy) => {
    let inside = false, near = false;
    for (const [bx, by, r] of blobs) { const d = Math.hypot(x - bx, y - by); if (d <= r) inside = true; else if (d <= r + 1) near = true; }
    if (inside) p.blendPx(sx, sy, (x + y) < -3 ? C[1] : C[0], ink);
    else if (near) p.blendPx(sx, sy, C[2], rim);
  });
  const [b0x, b0y, b0r] = blobs[0];
  p.blend(b0x - b0r * 0.45, b0y - b0r * 0.55, C[3], 0.9 * ink);
  p.blend(b0x - b0r * 0.45 + 1, b0y - b0r * 0.55, C[2], 0.8 * ink);
  // 왕관: 짧고 굵은 먹 혀들이 바깥으로 솟았다 떨어진다
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * 6.28 + 0.5, q = clamp(k / 0.35);
    if (q >= 1) continue;
    const d0 = 4 * grow, d1 = d0 + 7 * Math.sin(q * Math.PI);
    TL(p, Math.cos(a) * d0, Math.sin(a) * d0, Math.cos(a) * d1, Math.sin(a) * d1, C[1], 0.9);
    p.blend(Math.cos(a) * d1, Math.sin(a) * d1, C[4], 0.9 * (1 - q));
  }
  // 줄기와 방울: 앞(오른쪽)으로 더 많이, 늘어졌다가 둥글게 떨어진다
  for (let i = 0; i < 13; i++) {
    const a = (i < 9 ? R.range(-1.1, 1.1) : R.range(2.2, 4.1)), sp = R.range(15, 27), life = R.range(0.45, 0.85);
    const s = clamp(k / life);
    if (s >= 1) continue;
    const d = 3 + sp * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 9 * s * s;
    const tail = 5 * (1 - s) + 0.5;
    for (let j = 0; j <= tail; j += 0.5) p.blend(x - Math.cos(a) * j, y - Math.sin(a) * j - 2 * s * j / tail, C[1], (1 - s) * (1 - j / (tail + 1)));
    p.disc(x, y, R.range(0.7, 1.4) * (1 - s * 0.4), C[0], 1 - s * 0.6);
    p.blend(x - 0.5, y - 0.6, s < 0.4 ? C[4] : C[3], 0.95 * (1 - s));
  }
}
