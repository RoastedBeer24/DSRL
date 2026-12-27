// 요괴의 산의 등롱(구역 환경): 0번은 꺼진 돌등롱, 1번부터는 불이 켜져 창호가 주황으로 달아오르고 불꽃이 일렁인다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env lantern", desc: "A mossy stone shrine lantern: frame 0 unlit, frames 1-8 lit with a flickering paper-orange glow.",
  tags: ["dsrl", "env"], size: [64, 84], density: 2, origin: [32, 42], duration: 0.9, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#8a2a12", "#e8641e", "#ffb04a", "#ffe9b0"], stone: ["#2a2f3c", "#4a5266", "#78839a", "#b4bfcf"] },
};
let S, F;
const M = ["#2f5a3c", "#5a9a58"].map(hex);
const shade = (u) => u < 0.25 ? S[3] : u < 0.55 ? S[2] : u < 0.82 ? S[1] : S[0];
export function draw(p, t, o) {
  p = hd(p);
  S = o.stone.map(hex); F = o.palette.map(hex);
  const f = Math.round(t * 10), lit = f > 0, ph = (f - 1) / 8;
  const box = (x0, y0, x1, y1, k = 0) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => {
    const u = (x - x0) / (x1 - x0), v = (y - y0) / (y1 - y0);
    p.blendPx(sx, sy, y < y0 + 0.8 ? S[3] : shade(clamp(u * 0.8 + v * 0.25 + k)), 1);
  });
  // 받침, 기둥, 중대
  box(-9, 15, 9, 19, 0.1); box(-6.5, 12.5, 6.5, 15); box(-3, 3, 3, 12.5, 0.05); box(-7.5, 0, 7.5, 3.2);
  // 화사석(불집)
  box(-6, -10, 6, 0, 0.12);
  const fl = 0.86 + 0.14 * Math.sin(ph * TAU * 2);
  p.each(-4, -8.6, 4, -1, (x, y, sx, sy) => {
    const d = Math.hypot(x / 4, (y + 4.4) / 4.4);
    if (!lit) { p.blendPx(sx, sy, mix(hex("#12141c"), hex("#2a2f3c"), clamp(d)), 1); return; }
    p.blendPx(sx, sy, d < 0.35 ? F[3] : d < 0.65 ? mix(F[3], F[2], (d - 0.35) / 0.3) : mix(F[2], F[1], clamp((d - 0.65) / 0.4)), fl);
  });
  p.rect(-0.4, -8.6, 0.8, 7.6, S[0], 1); p.rect(-4, -5.2, 8, 0.8, S[0], 1);
  if (lit) {   // 불꽃
    const h = 4.4 + 0.9 * Math.sin(ph * TAU * 3);
    p.each(-2.4, -8, 2.4, -1, (x, y, sx, sy) => {
      const v = (-1.4 - y) / h, w = 1.9 * Math.sqrt(clamp(v * 4)) * (1 - v), sway = 0.7 * v * Math.sin(ph * TAU * 2 + v * 3);
      if (v > 0 && v < 1 && Math.abs(x - sway) < w) p.blendPx(sx, sy, Math.abs(x - sway) < w * 0.45 ? WHITE : F[3], 0.95);
    });
  }
  // 지붕: 처마가 들린 갓
  p.each(-13, -18, 13, -8.5, (x, y, sx, sy) => {
    const u = Math.abs(x) / 12.5, top = -17.5 + 7.6 * Math.pow(u, 0.75) - (u > 0.86 ? (u - 0.86) * 14 : 0), bot = -9.4 - (u > 0.7 ? (u - 0.7) * 5 : 0);
    if (u > 1 || y < top || y > bot) return;
    const e = y - top;
    p.blendPx(sx, sy, e < 0.9 ? S[3] : bot - y < 0.9 ? S[0] : shade(clamp(0.35 + (x / 12.5) * 0.35 + e * 0.05)), 1);
    if (e < 2.2 && Math.sin(x * 1.9 + 1) + Math.sin(x * 0.7) > 0.7) p.blendPx(sx, sy, e < 1.1 ? M[1] : M[0], 0.95);
  });
  // 보주
  p.disc(0, -18.6, 1.9, S[1], 1); p.disc(-0.4, -19, 1.1, S[3], 1);
  if (lit) for (let i = 0; i < 4; i++) {   // 떠오르는 불티
    const u = (ph + i / 4) % 1;
    p.blend(Math.sin(i * 2.4 + u * 4) * 6, -8 - u * 11, F[2], (1 - u) * 0.9);
  }
}
