// 가시덩굴의 꽃봉오리(세계수의 숲 구역 환경): 덩굴 끝에 달린 급소. 쏘아 맞히면 덩굴이 물러난다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env briar", desc: "A swollen magenta briar bud wrapped by thorny green sepals, pulsing with a yellow glow at its heart.",
  tags: ["dsrl", "env", "loop"], size: [80, 80], density: 2, origin: [40, 40], duration: 1.2, loop: true, fps: 14, bg: "dark", options: {},
};
const G = ["#12280f", "#2c6424", "#66b848", "#dcffb0"].map(hex), F = ["#6a0e44", "#c42a78", "#ff7ab4", "#ffd8ea"].map(hex), Y = hex("#fff07a");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, b = 1 + 0.07 * Math.sin(ph * TAU);
  for (let i = 0; i < 7; i++) {   // 가시 꽃받침
    const a = i * TAU / 7 + 0.2 + 0.05 * Math.sin(ph * TAU + i), x1 = Math.cos(a) * 10, y1 = Math.sin(a) * 10, x2 = Math.cos(a + 0.24) * 17, y2 = Math.sin(a + 0.24) * 17;
    for (let k = -4; k <= 4; k++) { const n = k * 0.6; p.line(x1 - Math.sin(a) * n, y1 + Math.cos(a) * n, x2, y2, k < -2 ? G[3] : k < 1 ? G[2] : G[1], 1); }
  }
  p.each(-13, -13, 13, 13, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / (11 * b), a = Math.atan2(y, x);
    if (d > 1) return;
    const s = Math.sin(a * 3 + d * 6.5), e = Math.cos(a * 3 + d * 6.5);   // 말린 꽃잎
    let c = d > 0.92 ? F[0] : s > 0.55 ? F[2] : s > -0.35 ? F[1] : F[0];
    if (e > 0.9 && d > 0.3) c = F[3];
    if (d < 0.34) c = mix(WHITE, Y, clamp(d * 3.2));
    p.blendPx(sx, sy, c, 1);
  });
  p.ring(0, 0, 4.2 * b, 1, F[3], 0.9);
  for (let i = 0; i < 5; i++) { const u = (ph + i / 5) % 1, a = i * 2.4; p.disc(Math.cos(a) * (8 + u * 9), Math.sin(a) * (8 + u * 9), 0.9 * (1 - u) + 0.2, Y, 1 - u); }
}
