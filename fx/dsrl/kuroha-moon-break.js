// 흑월이 깨질 때: 검은 달에 흰 금이 번개처럼 번지고, 한 번 하얗게 번쩍인 뒤 원반이 검은 조각으로 갈라져
// 붉은 테를 단 채 바깥으로 흩어지고, 가운데서 먹물이 왕관처럼 터져 위·옆·아래로 쏟아진다. 진홍 충격파 고리 둘. 0.9초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TA = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, a);
});
const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL kuroha black moon break", desc: "The black moon shatters: white cracks race across it, a white flash, the disc splits into black shards with crimson edges flying out, ink bursts out in a crown, two crimson shockwave rings.",
  tags: ["dsrl", "shadow", "explosion", "one-shot"],
  size: [280, 280], density: 2, origin: [140, 140], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#030205", "#140a1c", "#4a1a5a", "#ff2a4a", "#ffa0b8", "#b47aff"], seed: 11 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration, R0 = 20;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const cracks = [];
  for (let i = 0; i < 7; i++) {
    let a = R.range(0, 6.28), x = R.range(-3, 3), y = R.range(-3, 3); const pts = [[x, y]];
    for (let j = 0; j < 5; j++) { a += R.range(-0.6, 0.6); x += Math.cos(a) * 4.2; y += Math.sin(a) * 4.2; pts.push([x, y]); }
    cracks.push(pts);
  }
  const shards = [];
  for (let i = 0; i < 14; i++) shards.push([R.range(0, 6.28), R.range(4, R0 - 2), R.range(40, 80), R.range(-14, 14), R.range(2, 4.5)]);
  const crackEnd = 0.22;
  if (k < crackEnd) {
    const u = k / crackEnd;
    p.disc(0, 0, R0, C[0], 1);
    TA(p, 0, 0, R0 + 1, 2, C[3], 1);
    for (const pts of cracks) {
      const n = Math.floor(u * pts.length * 1.2);
      for (let j = 1; j < Math.min(n, pts.length); j++) TL(p, pts[j - 1][0], pts[j - 1][1], pts[j][0], pts[j][1], j < 3 ? WHITE : C[4], 1);
    }
    if (u > 0.8) p.disc(0, 0, 6 * (u - 0.8) * 5, WHITE, 0.9);
    return;
  }
  const s = (k - crackEnd) / (1 - crackEnd);
  if (s < 0.08) { p.disc(0, 0, R0 + 4, WHITE, 0.95); p.disc(0, 0, R0 + 10, C[4], 0.4); }
  // 충격파 고리 둘
  for (const [st, sp, w] of [[0, 46, 3], [0.12, 34, 2]]) {
    const q = clamp((s - st) / 0.7); if (q <= 0 || q >= 1) continue;
    const rr = R0 + sp * ease.outCubic(q);
    TA(p, 0, 0, rr, w * (1 - q) + 0.6, C[3], 0.85 * (1 - q));
    TA(p, 0, 0, rr - w, 1, C[4], 0.6 * (1 - q));
  }
  // 먹 왕관: 굵은 먹 줄기가 사방으로 터진다
  for (let i = 0; i < 16; i++) {
    const a = (i / 16) * 6.28 + R.range(-0.15, 0.15), v = R.range(24, 40), life = R.range(0.5, 0.85);
    const u = clamp(s / life); if (u >= 1) continue;
    const d = R0 * 0.5 + v * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 18 * u * u;
    const len = 10 * (1 - u) + 1;
    for (let j = 0; j <= len; j += 0.5) {
      const xx = x - Math.cos(a) * j, yy = y - Math.sin(a) * j;
      p.disc(xx, yy, 1.3 * (1 - j / len) + 0.3, C[0], (1 - u) * 0.9);
    }
    p.blend(x - 0.5, y - 0.5, C[5], 0.9 * (1 - u));
  }
  // 검은 조각: 붉은 테를 단 삼각 조각이 돌며 날아간다
  for (const [a, d0, v, spin, sz] of shards) {
    const u = clamp(s / 0.9); if (u >= 1) continue;
    const d = d0 + v * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 12 * u * u, r = a + spin * u;
    const pts = [0, 2.1, 4.2].map((q) => [x + Math.cos(r + q) * sz * (q ? 0.7 : 1), y + Math.sin(r + q) * sz * (q ? 0.7 : 1)]);
    p.each(x - sz - 1, y - sz - 1, x + sz + 1, y + sz + 1, (px, py, sx, sy) => {
      const [A, B, Cc] = pts;
      const s1 = (B[0] - A[0]) * (py - A[1]) - (B[1] - A[1]) * (px - A[0]);
      const s2 = (Cc[0] - B[0]) * (py - B[1]) - (Cc[1] - B[1]) * (px - B[0]);
      const s3 = (A[0] - Cc[0]) * (py - Cc[1]) - (A[1] - Cc[1]) * (px - Cc[0]);
      if ((s1 >= 0 && s2 >= 0 && s3 >= 0) || (s1 <= 0 && s2 <= 0 && s3 <= 0)) p.blendPx(sx, sy, C[0], 1 - u * u);
    });
    p.blend(pts[0][0], pts[0][1], C[3], 1 - u);
    p.blend((pts[0][0] + pts[1][0]) / 2, (pts[0][1] + pts[1][1]) / 2, C[3], 0.8 * (1 - u));
  }
}
