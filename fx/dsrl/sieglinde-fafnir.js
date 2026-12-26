// 용 가르기의 용 혼(반복): 적의 뒤에 솟는 거대한 용의 넋. 정면을 본 머리와 치켜든 뿔, 좌우로 활짝 편 날개. 몸은 비치는 녹색 불길이고 테와 눈이 빛난다.
// 좌우가 같아 게임에서 가운데를 갈라 두 조각으로 그린다. 0.6초 반복. 원점은 가슴.
import { fit, WHITE, clamp, tileNoise } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde fafnir", desc: "The ghost of a huge dragon rising behind the target, facing the viewer, looping: wedge head with swept horns and slanted burning eyes, wings spread wide, see-through body of green fire with a bright licking rim.",
  tags: ["dsrl", "dragon", "ghost", "burst", "loop"], size: [496, 400], density: 2, origin: [248, 212], duration: 0.6, loop: true, fps: 12, bg: "dark",
  options: { palette: ["#041512", "#0c4a3c", "#1f9c78", "#58ecb0", "#c8ffe8"] },
};
const TAU = Math.PI * 2;
const bez = (a, b, c, n) => Array.from({ length: n }, (_, i) => { const s = (i + 1) / n, r = 1 - s; return [r * r * a[0] + 2 * r * s * b[0] + s * s * c[0], r * r * a[1] + 2 * r * s * b[1] + s * s * c[1]]; });
function sd(P, x, y) {   // 다각형까지의 거리 (안쪽이 음수)
  let d = 1e9, ins = false;
  for (let i = 0, j = P.length - 1; i < P.length; j = i++) {
    const [ax, ay] = P[j], [bx, by] = P[i], ex = bx - ax, ey = by - ay, wx = x - ax, wy = y - ay, h = clamp((wx * ex + wy * ey) / (ex * ex + ey * ey || 1));
    d = Math.min(d, Math.hypot(wx - ex * h, wy - ey * h));
    if (by > y !== ay > y && x < ((ax - bx) * (y - by)) / (ay - by) + bx) ins = !ins;
  }
  return ins ? -d : d;
}
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = t / meta.duration, f = Math.sin(ph * TAU), br = Math.cos(ph * TAU);
  // 오른쪽 반만 만들고 뒤집는다
  const wr = [56, -54 - 4 * f], tips = [[116, -62 - 7 * f], [112, -14 - 5 * f], [90, 24 - 3 * f], [58, 44]];
  const wing = [[6, -10], ...bez([6, -10], [26, -46 - 3 * f], wr, 6), ...bez(wr, [84, -72 - 6 * f], tips[0], 6)];
  for (let i = 0; i < 4; i++) { const a = tips[i], b = i < 3 ? tips[i + 1] : [10, 30], m = [(a[0] + b[0]) / 2 * 0.82, (a[1] + b[1]) / 2 - 8]; wing.push(...bez(a, m, b, 6)); }
  const hy = br * 1.5;
  const head = [[-1, -64], [6, -62], [10, -56], [14, -52], [23, -50], [16, -44], [21, -38], [13, -36], [10, -26], [8, -17], [4, -12], [-1, -11]].map(([x, y]) => [x, y + hy]);
  const horn = [[5, -60 + hy], ...bez([5, -60 + hy], [20, -68 + hy], [25, -96 + hy], 8), ...bez([25, -96 + hy], [30, -66 + hy], [12, -53 + hy], 8)];
  const body = [[-1, -34], [7, -30], ...bez([7, -30], [5, -14], [17, -7], 5), ...bez([17, -7], [15, 20], [6, 40], 6), ...bez([6, 40], [2, 62], [-1, 88], 5)];
  const jawY = -20 + hy;
  p.each(-122, -104, 122, 92, (x, y, sx, sy) => {
    const X = Math.abs(x), n = tileNoise(X * 0.07, y * 0.07 + ph * 4, 4, 4, 5), n2 = tileNoise(X * 0.16 + 9, y * 0.12 + ph * 8, 8, 8, 2);
    const lick = (n - 0.5) * 7 + (n2 - 0.5) * 4;
    const dw = sd(wing, X, y) + lick * clamp((X - 14) / 20), dh = Math.min(sd(head, X, y), sd(horn, X, y)) + lick * 0.25, db = sd(body, X, y) + lick * 0.6;
    const front = Math.min(dh, db), d = front < 0 ? front : Math.min(front, dw), low = clamp((92 - y) / 60);
    if (d > 5) return;
    if (d > 0) { p.blendPx(sx, sy, C[2], (1 - d / 5) ** 2 * 0.5 * low); return; }
    const rim = clamp(1 + d / (dh < 0 ? 2.2 : 3.4));
    if (front < 0) {
      p.blendPx(sx, sy, C[0], (dh < 0 ? 0.88 : 0.7) * low);
      if (dh >= 0) { const q = ((y - X * 0.7 + 200) % 8) / 8; if (X < 7.5 - Math.abs(y) * 0.07) p.blendPx(sx, sy, C[2], (0.15 + 0.6 * q * q) * low); }      // 배의 비늘 마디
    } else {
      const hot = clamp(1 + d / 26) ** 2;                                                                                // 막 가장자리로 갈수록 타오른다
      p.blendPx(sx, sy, C[1], (0.42 + 0.3 * n) * low); p.blendPx(sx, sy, C[2], hot * (0.25 + 0.75 * n) * 0.75 * low);
      let b = 1e9; for (const q of tips) { const ex = q[0] - wr[0], ey = q[1] - wr[1], h = clamp(((X - wr[0]) * ex + (y - wr[1]) * ey) / (ex * ex + ey * ey)); b = Math.min(b, Math.hypot(X - wr[0] - ex * h, y - wr[1] - ey * h) + h * 0.7); }
      if (b < 1.8) p.blendPx(sx, sy, C[3], (1 - b / 1.8) * 0.9 * low);                                                   // 날개뼈
    }
    
    if (rim > 0) p.blendPx(sx, sy, rim > 0.6 ? C[4] : C[3], (rim > 0.6 ? 0.95 : rim * 1.1) * low);
    if (dh < 0) {
      const ex = X - 7.2, ey = y + 43 - hy, u = ex * 0.88 + ey * 0.47 * -1, v = ex * 0.47 + ey * 0.88, e = (u / 4.6) ** 2 + (v / 1.7) ** 2;   // 치켜뜬 눈
      if (e < 1) p.blendPx(sx, sy, e < 0.45 ? WHITE : C[4], 1); else if (e < 4) p.blendPx(sx, sy, C[3], (1 - (e - 1) / 3) * 0.7);
      const jw = Math.abs(y - jawY - X * 0.55 + 3) ; if (X < 9 && jw < 0.9) p.blendPx(sx, sy, C[3], 0.9);                  // 다문 입
      if (Math.hypot(X - 3, y - jawY + 9) < 1.1) p.blendPx(sx, sy, C[3], 0.9);                                             // 콧구멍
      if (X < 0.8 && y < -28 + hy) p.blendPx(sx, sy, C[2], 0.6);
    }
  });
}
