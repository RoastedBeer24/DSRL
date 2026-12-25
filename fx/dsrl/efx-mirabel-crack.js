// 마법 왕국 미라벨 바닥 '깨지는 거울': 하늘 자체가 거울처럼 금이 간다. 가운데에서 꺾인 금이 여덟 갈래로 빠르게 뻗고,
// 갈래마다 잔가지가 돋으며, 금과 금 사이를 거미줄 같은 동심 금이 잇는다. 하얗게 번쩍였다가 보랏빛으로 식으며 사라진다. 1.1초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 진짜 반투명 선 (p.line 의 알파는 망점이 되므로)
const seg = (p, ax, ay, bx, by, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(bx - ax), Math.abs(by - ay))));
  for (let i = 0; i <= n; i++) p.blend(ax + (bx - ax) * i / n, ay + (by - ay) * i / n, c, a);
};

export const meta = {
  name: "DSRL mirabel crack", desc: "The sky cracks like a mirror: jagged cracks race out in eight branches with twigs, joined by spiderweb rings; a white flash cooling to violet before it fades.",
  tags: ["dsrl", "fantasy", "mirror", "crack", "one-shot"],
  size: [300, 300], density: 2, origin: [150, 150], duration: 1.1, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1e0e3a", "#5a3a9a", "#a884f0", "#e6dcff", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const grow = ease.outQuart(clamp(t / 0.28));
  const fade = 1 - ease.inQuad(clamp((k - 0.35) / 0.62));
  const col = (u) => (t < 0.12 ? WHITE : u < 0.25 + 0.4 * (1 - k) ? C[3] : C[2]);
  const arms = [];
  for (let i = 0; i < 8; i++) {
    const a0 = i / 8 * Math.PI * 2 + R.range(-0.2, 0.2), L = R.range(54, 70);
    const pts = [[0, 0]];
    let x = 0, y = 0, a = a0;
    for (let s = 0; s < 7; s++) { a = a0 + R.range(-0.32, 0.32); x += Math.cos(a) * L / 7; y += Math.sin(a) * L / 7; pts.push([x, y]); }
    arms.push(pts);
    // 잔가지
    const tw = [];
    for (let j = 0; j < 2; j++) {
      const si = 2 + Math.floor(R.next() * 4), ta = a0 + (R.next() < 0.5 ? -1 : 1) * R.range(0.5, 0.9), tl = R.range(7, 14);
      tw.push([si, ta, tl]);
    }
    arms[i].tw = tw;
  }
  // 굵은 금 (두 겹: 흰 심 + 옆 한 줄 옅은 빛)
  for (const pts of arms) {
    const n = (pts.length - 1) * grow;
    for (let s = 0; s < Math.ceil(n); s++) {
      const f = Math.min(1, n - s), [ax, ay] = pts[s], [bx, by] = pts[s + 1];
      const ex = ax + (bx - ax) * f, ey = ay + (by - ay) * f, u = s / (pts.length - 1);
      seg(p, ax, ay, ex, ey, col(u), fade);
      if (u < 0.6) seg(p, ax + 1, ay, ex + 1, ey, C[2], 0.45 * fade * (1 - u));
    }
    for (const [si, ta, tl] of pts.tw) {
      if (n < si + 0.5) continue;
      const g2 = clamp((n - si - 0.5) / 1.5), [sx, sy] = pts[si];
      seg(p, sx, sy, sx + Math.cos(ta) * tl * g2, sy + Math.sin(ta) * tl * g2, C[2], 0.8 * fade);
    }
  }
  // 거미줄 동심 금: 이웃한 갈래의 같은 마디를 잇는다 (꺾인 선)
  const skip = [3, 5].map(() => arms.map(() => R.next() < 0.45));
  for (const [ri, ring] of [3, 5].entries()) {
    const show = clamp((grow * 7 - ring) / 1.5);
    if (show <= 0) continue;
    for (let i = 0; i < 8; i++) {
      if (skip[ri][i]) continue;
      const a = arms[i][ring], b = arms[(i + 1) % 8][ring];
      const mx = (a[0] + b[0]) / 2 * 0.92, my = (a[1] + b[1]) / 2 * 0.92;
      seg(p, a[0], a[1], mx, my, C[2], 0.7 * show * fade);
      seg(p, mx, my, b[0], b[1], C[2], 0.7 * show * fade);
    }
  }
  // 깨진 면: 금과 금 사이 유리 몇 장이 빛을 받아 차례로 번쩍인다 (거울 조각의 반짝임)
  for (let i = 0; i < 8; i += 2) {
    const r0 = 1 + (i % 3), r1 = r0 + 2, t0 = 0.22 + 0.07 * i, s2 = (t - t0) / 0.35;
    if (s2 < 0 || s2 > 1 || grow < 0.9) continue;
    const q = [arms[i][r0], arms[i][r1], arms[(i + 1) % 8][r1], arms[(i + 1) % 8][r0]], b = Math.sin(s2 * Math.PI) * fade;
    let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (const [x, y] of q) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
    p.each(x0, y0, x1, y1, (lx, ly, sx, sy) => {
      let ins = false;
      for (let a = 0, c = 3; a < 4; c = a++) {
        const [xa, ya] = q[a], [xc, yc] = q[c];
        if ((ya > ly) !== (yc > ly) && lx < (xc - xa) * (ly - ya) / (yc - ya) + xa) ins = !ins;
      }
      if (!ins) return;
      const band = Math.abs(((lx + ly) * 0.5 - (x0 + y0) * 0.5) - s2 * (x1 - x0 + y1 - y0) * 0.5);
      p.blendPx(sx, sy, band < 1.5 ? WHITE : C[3], (band < 1.5 ? 0.7 : 0.22) * b);
    });
  }
  // 가운데 번쩍임과 깨진 점
  if (t < 0.2) { const f = 1 - t / 0.2; p.disc(0, 0, 7, WHITE, f); p.disc(0, 0, 14, C[3], 0.35 * f); }
  // 금을 따라 튀는 반짝이
  for (let i = 0; i < 10; i++) {
    const arm = arms[i % 8], si = 1 + (i * 3) % 6, t0 = 0.1 + 0.05 * i, s = (t - t0) / 0.25;
    if (s < 0 || s > 1) continue;
    const [x, y] = arm[si], b = Math.sin(s * Math.PI);
    p.blend(x, y, WHITE, b);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1], [2, 0], [-2, 0]]) p.blend(x + dx, y + dy, C[3], 0.55 * b);
  }
}
