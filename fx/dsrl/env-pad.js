// 충전 발판(폐허 도시 구역 환경): 바닥에 누운 육각 발판. 청록 빛줄이 가운데 번개 표시로 흘러든다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env pad", desc: "A hexagonal charging plate lying on the ground, dark steel with teal light channels flowing toward a bolt emblem.",
  tags: ["dsrl", "env", "loop"], size: [116, 88], density: 2, origin: [58, 44], duration: 1, loop: true, fps: 15, bg: "dark", options: {},
};
const S = ["#101822", "#223244", "#3c556c", "#7c9cb4"].map(hex), E = ["#0a6a6a", "#22d8c0", "#a8fff0"].map(hex);
const hexd = (x, y) => { const ax = Math.abs(x), ay = Math.abs(y); return Math.max(ax * 0.866 + ay * 0.5, ay); };
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-29, -20, 29, 22, (x, y, sx, sy) => {
    const Y = y / 0.7, d = hexd(x, Y), side = hexd(x, (y - 2.6) / 0.7);
    if (d > 24) { if (side < 24 && y > 0) p.blendPx(sx, sy, S[0], 1); return; }
    const a = Math.atan2(Y, x), sec = Math.abs(((a / TAU * 6 + 6.5) % 1) - 0.5);   // 꼭짓점 여섯 줄
    let c = d > 22.6 ? S[3] : d > 19.8 ? S[2] : d > 18.6 ? S[0] : mix(S[1], S[2], clamp(0.4 - Y / 60 + 0.12 * Math.sin(x * 0.9)));
    if (sec * d * 1.05 < 0.95 && d > 10.2 && d < 19.6) { const fl = ((d / 9 + ph) % 1 + 1) % 1; c = fl > 0.55 ? mix(E[1], E[2], (fl - 0.55) * 2.2) : E[0]; }
    if (Math.abs(d - 9.6) < 0.7) c = E[1];
    if (d < 8.9) c = mix(S[0], E[0], 0.35);
    p.blendPx(sx, sy, c, 1);
  });
  const b = [[1.8, -5.6], [-3.4, 0.7], [-0.4, 0.7], [-1.8, 5.4], [3.6, -1], [0.5, -1]], g = 0.7 + 0.3 * Math.sin(ph * TAU);   // 번개 표시
  p.each(-5, -7, 5, 7, (x, y, sx, sy) => {
    let on = false;
    for (let i = 0, j = 5; i < 6; j = i++) if ((b[i][1] > y) !== (b[j][1] > y) && x < (b[j][0] - b[i][0]) * (y - b[i][1]) / (b[j][1] - b[i][1]) + b[i][0]) on = !on;
    if (on) p.blendPx(sx, sy, mix(E[1], WHITE, g), 1);
  });
  for (let i = 0; i < 5; i++) { const u = (ph + i / 5) % 1; p.disc(Math.sin(i * 2.7) * 14, 4 - u * 18, 0.8 * (1 - u) + 0.2, E[2], (1 - u) * 0.9); }
}
