// 욕망의 하늘의 감로 방울(보스전 환경): 분홍 연꽃잎에 받친 금빛 방울. 받으면 버스트가 차지만 그 자리에 곧 가시가 돋는다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env dew", desc: "A golden drop of nectar cradled by pink lotus petals, gleaming and dripping, one dark thorn beneath.",
  tags: ["dsrl", "env", "loop"], size: [64, 72], density: 2, origin: [32, 38], duration: 1.2, loop: true, fps: 15, bg: "dark", options: {},
};
const G = ["#8a4a10", "#e89a20", "#ffd860", "#fff6c8"].map(hex), P = ["#6a1848", "#c84880", "#ff9cc4", "#ffd8e8"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, b = 1 + 0.05 * Math.sin(ph * TAU);
  const petal = (a, L, w, k) => { const c = Math.cos(a), n = Math.sin(a); p.each(-16, -12, 16, 16, (x, y, sx, sy) => { const X = x, Y = y - 6, u = X * c + Y * n, v = -X * n + Y * c; if (u < 0 || u > L) return; const q = w * Math.sin((u / L) ** 0.75 * Math.PI); if (Math.abs(v) < q) p.blendPx(sx, sy, Math.abs(v) > q - 0.7 ? P[0] : u > L * 0.72 ? P[3] : v < 0 ? P[2] : k, 1); }); };
  for (const a of [-2.75, -0.39, -2.35, -0.79]) petal(a, 13, 3.6, P[1]);
  p.each(-9, -17, 9, 9, (x, y, sx, sy) => {   // 방울
    const v = (y + 15) / 21, w = v < 0 ? 0 : 7 * b * Math.sin(Math.min(1, v * 0.98) ** 1.5 * Math.PI) ** 0.62;
    if (v > 1 || Math.abs(x) > w) return;
    const l = Math.hypot((x + 2) / 7, (y - 0) / 8);
    p.blendPx(sx, sy, Math.abs(x) > w - 0.8 ? G[0] : l < 0.32 ? G[3] : l < 0.8 ? G[2] : G[1], 1);
  });
  p.disc(-2.2, -2.4, 1.3, WHITE, 0.95);
  for (const a of [-2.95, -0.19, 2.6, 0.54, 1.57]) petal(a, a > 0 ? 8 : 12, 3.4, P[1]);
  for (let i = 0; i < 3; i++) { const k = (ph + i / 3) % 1; p.disc((i - 1) * 4, 11 + k * 8, 0.9 * (1 - k * 0.5), G[2], 1 - k); }
}
