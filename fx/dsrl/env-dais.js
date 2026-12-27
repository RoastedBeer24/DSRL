// 높은 서가의 우러르는 자리(보스전 환경): 바닥에 놓인 은백·금 별 단. 안에 서면 버스트가 빨리 차지만 눈에 띄어 탄이 날아온다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env dais", desc: "A flat silver and gold star dais with a rotating eight-point star, laurel ring and rising light motes.",
  tags: ["dsrl", "env", "loop"], size: [144, 112], density: 2, origin: [72, 64], duration: 2.4, loop: true, fps: 12, bg: "dark", options: {},
};
const S = ["#26345c", "#5a74a8", "#a8bce0", "#f0f6ff"].map(hex), G = ["#7a5418", "#e8b840", "#fff0b0"].map(hex), B = hex("#4a78ff");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, R = 30;
  p.each(-33, -20, 33, 25, (x, y, sx, sy) => {
    const Y = y / 0.6, d = Math.hypot(x, Y), a = Math.atan2(Y, x), rim = Math.hypot(x, (y - 3.4) / 0.6);
    if (d > R) { if (rim < R && y > 0) p.blendPx(sx, sy, y > Math.sqrt(R * R - x * x) * 0.6 + 2.2 ? S[0] : S[1], 1); return; }
    const st = (q, k, off) => { const m = Math.abs((((a + off) / TAU * k) % 1 + 1) % 1 - 0.5) * 2; return d < q * (0.42 + 0.58 * m ** 1.6); };
    if (d > R - 1.5) { p.blendPx(sx, sy, y < 0 ? G[2] : G[1], 1); return; }
    if (d > R - 6) { const m = ((a / TAU * 24) % 1 + 1) % 1; p.blendPx(sx, sy, Math.abs(m - 0.5) < 0.3 && Math.abs(d - R + 3.7) < 1.5 * (1 - Math.abs(m - 0.5) * 2.4) ? G[1] : S[1], 0.95); return; }
    if (d > R - 7) { p.blendPx(sx, sy, G[0], 1); return; }
    const o = ph * TAU / 8;
    if (d < 4) { p.blendPx(sx, sy, d < 2 ? WHITE : G[2], 1); return; }
    if (st(21, 8, o)) { const h = (((a + o) / TAU * 8) % 1 + 1) % 1; p.blendPx(sx, sy, h < 0.5 ? S[3] : S[2], 0.95); return; }
    p.blendPx(sx, sy, mix(S[0], B, 0.35 + 0.15 * Math.sin(ph * TAU * 2 - d * 0.3)), 0.8);
  });
  for (let i = 0; i < 9; i++) { const k = (rand(i, 1) + ph * 2) % 1, a = rand(i, 2) * TAU, r = 8 + 18 * rand(i, 3); p.line(Math.cos(a) * r, Math.sin(a) * r * 0.6 - k * 22, Math.cos(a) * r, Math.sin(a) * r * 0.6 - k * 22 - 3, i % 2 ? G[2] : S[3], 0.9 * Math.sin(k * Math.PI)); }
}
