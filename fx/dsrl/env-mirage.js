// 신기루(사막 구역 환경): 아지랑이 위에 떠 있는 작은 오아시스. 금빛 고리 안에서 물과 야자수가 일렁인다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env mirage", desc: "A mirage bubble: a tiny oasis with two palms over blue water wavering inside a golden heat-haze ring.",
  tags: ["dsrl", "env", "loop"], size: [104, 104], density: 2, origin: [52, 52], duration: 1.4, loop: true, fps: 14, bg: "dark", options: {},
};
const G = ["#a8641a", "#ffc860", "#fff2c0"].map(hex), W = ["#1a6aa8", "#58d0f0"].map(hex), P = ["#1c6a3a", "#66d070"].map(hex), T = hex("#8a5226");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, wv = (y) => 1.1 * Math.sin(y * 0.55 + ph * TAU);
  p.each(-23, -23, 23, 23, (x, y, sx, sy) => {
    const a = Math.atan2(y, x), d = Math.hypot(x, y) + 0.8 * Math.sin(a * 5 + ph * TAU);
    if (d > 22) return;
    const e = clamp(1 - Math.abs(d - 19.6) / 2.4), X = x + wv(y);
    let c = mix(G[0], G[1], clamp(0.5 - y / 34)), k = 0.3 * clamp((20 - d) / 5);
    const wd = (X / 13.5) ** 2 + ((y - 8) / 3.6) ** 2;   // 물
    if (wd < 1) { c = Math.sin(X * 0.9 + y * 2.4 + ph * TAU * 2) > 0.62 ? WHITE : wd > 0.76 ? G[2] : mix(W[1], W[0], clamp((y - 6) / 5)); k = 0.95; }
    if (e > k) { k = e; c = e > 0.7 ? G[2] : G[1]; }
    p.blendPx(sx, sy, c, k);
  });
  for (const [bx, h, s] of [[-4, 13, -1], [5, 10, 1]]) {
    let X = bx + wv(6), Y = 6;
    for (let i = 1; i <= 5; i++) { const u = i / 5, ny = 6 - h * u, nx = bx + s * 2.4 * u * u + wv(ny); p.line(X, Y, nx, ny, T, 1); p.line(X + 0.7, Y, nx + 0.7, ny, G[0], 1); X = nx; Y = ny; }
    for (let i = 0; i < 5; i++) { const a = -2.9 + i * 0.66 + 0.06 * Math.sin(ph * TAU + i), x1 = X + Math.cos(a) * 3.4, y1 = Y + Math.sin(a) * 2.8, x2 = X + Math.cos(a) * 6.6, y2 = Y + Math.sin(a) * 2.4 + 2.2; p.line(X, Y, x1, y1, P[1], 1); p.line(x1, y1, x2, y2, P[0], 1); p.line(X, Y - 0.6, x1, y1 - 0.6, P[1], 0.8); }
  }
}
