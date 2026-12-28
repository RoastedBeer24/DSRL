// 폭죽 상자(달밤 장터 구역 환경): 붉은 종이를 두른 나무 상자에 폭죽 세 자루가 꽂혀 있다. 심지 불꽃은 게임이 얹는다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env crate", desc: "A wooden firework crate wrapped with a red paper band and a gold burst emblem; three rockets stick out, a fuse curls up.",
  tags: ["dsrl", "env", "loop"], size: [76, 88], density: 2, origin: [38, 50], duration: 0.6, loop: true, fps: 15, bg: "dark", options: {},
};
const W = ["#2e180c", "#6a3c1c", "#a8683a", "#dca468"].map(hex), R = ["#7a1020", "#d8283a", "#ff7a6a"].map(hex), G = ["#c88a1c", "#ffd860"].map(hex), B = ["#1c3a8a", "#4a8af0"].map(hex), V = ["#4a2080", "#a868f0"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const j = Math.sin(t / meta.duration * TAU * 2) * 0.35;
  for (const [x, h, c] of [[-7, 13, B], [0, 17, R], [7, 13, V]]) {   // 폭죽 자루
    p.each(x - 3.2, -h - 9, x + 3.2, -4, (X, Y, sx, sy) => {
      const top = -h - 4, u = (X - x - j) / 2.7;
      if (Y < top) { const k = (Y + h + 8.6) / 4.6; if (k > 0 && Math.abs(u) < k * 1.15) p.blendPx(sx, sy, u < -0.2 ? G[1] : G[0], 1); return; }
      if (Math.abs(u) < 1) p.blendPx(sx, sy, Math.abs(((Y - X * 0.5) % 5 + 5) % 5) < 1.5 ? WHITE : u < -0.35 ? (c[2] || c[1]) : c === R ? R[1] : u > 0.55 ? c[0] : c[1], 1);
    });
  }
  p.each(-13, -8, 13, 13, (x, y, sx, sy) => {
    const e = Math.min(13 - Math.abs(x), y + 8, 13 - y), pl = ((y + 8) % 5.25), g = Math.sin(x * 0.7 + Math.floor((y + 8) / 5.25) * 2 + Math.sin(y * 3));
    let c = e < 0.9 ? W[0] : pl < 0.7 ? W[0] : pl < 1.5 ? W[3] : g > 0.7 ? W[1] : W[2];
    if (Math.abs(x) > 10 && e >= 0.9) c = Math.abs(x) < 10.7 ? W[0] : W[3];
    if (y > -2.4 && y < 7.4 && e >= 0.9) c = y < -1.4 || y > 6.4 ? G[1] : x < -7 ? R[2] : x > 8 ? R[0] : R[1];
    p.blendPx(sx, sy, c, 1);
  });
  for (let i = 0; i < 8; i++) { const a = i * TAU / 8, r = i % 2 ? 2.8 : 4.1; p.line(Math.cos(a) * 1.4, 2.5 + Math.sin(a) * 1.4, Math.cos(a) * r, 2.5 + Math.sin(a) * r, G[1], 1); }
  p.disc(0, 2.5, 1.2, WHITE, 1);
}
