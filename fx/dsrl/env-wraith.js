// 매달리는 원혼(저승 구역 환경): 검붉은 넋이 두 손을 앞으로 뻗는다. 이득이 되는 떠도는 혼(청록)과 색·모양을 갈랐다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env wraith", desc: "A clinging grudge spirit: dark crimson-violet flame body, hollow glowing eyes, open mouth and two thin reaching hands.",
  tags: ["dsrl", "env", "loop"], size: [72, 80], density: 2, origin: [36, 46], duration: 1, loop: true, fps: 16, bg: "dark", options: {},
};
const C = ["#2a0820", "#7a1440", "#d84066", "#ffb0b8"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-14, -22, 14, 13, (x, y, sx, sy) => {
    const v = clamp(-y / 21), sway = 4.4 * v * Math.sin(ph * TAU - v * 4.6), w = 8.6 * Math.pow(1 - v, 0.65) * (y > 0 ? Math.sqrt(clamp(1 - (y / 9.5) ** 2)) : 1) + (v > 0.2 ? 0.8 * Math.sin(y * 1.1 + ph * TAU * 2) * (1 - v) : 0);
    const d = Math.abs(x - sway) / Math.max(0.01, w);
    if (w < 0.3 || d > 1) return;
    const k = 1 - d;
    p.blendPx(sx, sy, k < 0.14 ? C[3] : k < 0.34 ? mix(C[2], C[1], (k - 0.14) * 5) : mix(C[1], C[0], clamp((k - 0.34) * 2.4)), clamp(0.55 + k) * (1 - v * 0.5));
  });
  const o = 0.5 + 0.5 * Math.sin(ph * TAU);
  for (const s of [-1, 1]) {
    p.disc(s * 3.1, -0.6, 1.9, C[3], 1); p.disc(s * 3.1, -0.6, 1.1, WHITE, 1);
    const hx = s * (12 + o * 1.4), hy = 5.5 - o * 2.6;   // 뻗은 손
    p.line(s * 6.5, 3, s * 10, 6.6, C[2], 1); p.line(s * 10, 6.6, hx, hy, C[2], 1); p.line(s * 6.5, 3.7, s * 10, 7.3, C[1], 1);
    for (let i = -1; i <= 1; i++) p.line(hx, hy, hx + i * 1.7 + s * 0.8, hy - 3.4 + Math.abs(i), C[3], 1);
  }
  p.each(-2.6, 2, 2.6, 7.4, (x, y, sx, sy) => { if ((x / 2.1) ** 2 + ((y - 4.6) / (1.7 + o)) ** 2 < 1) p.blendPx(sx, sy, C[3], 0.95); });
  for (let i = 0; i < 4; i++) { const u = (ph + i / 4) % 1; p.disc(Math.sin(i * 2.1 + u * 3) * 9, -4 - u * 15, 1 * (1 - u) + 0.2, C[2], 1 - u); }
}
