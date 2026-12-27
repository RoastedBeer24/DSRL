// 꽃이 지지 않는 뜰의 매화(보스전 환경): 0번은 봉오리, 1번부터는 활짝 핀 꽃이 천천히 숨 쉰다. 지나가면 피어나 탄을 막는다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env bud", desc: "Frame 0: a closed plum bud on a twig. Frames 1-12: a large open five-petal plum blossom with gold stamens breathing softly.",
  tags: ["dsrl", "env"], size: [128, 128], density: 2, origin: [64, 64], duration: 1.3, loop: true, fps: 10, bg: "dark", options: {},
};
const P = ["#7a2a5a", "#d8689c", "#ffb8d4", "#ffeef6"].map(hex), G = ["#b07820", "#f0c850", "#fff4c0"].map(hex), T = ["#2a1a24", "#5a3a44", "#8a6068"].map(hex), L = ["#2c5a4a", "#5a9a78"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const f = Math.round(t * 10);
  if (f === 0) {
    for (let i = 0; i < 26; i++) p.disc(-13 + i, 13 - i * 0.55 + 1.6 * Math.sin(i / 4), 1.7 - i * 0.03, i % 7 < 2 ? T[2] : T[1], 1);
    for (const [x, y, r] of [[2, -1, 7.6], [-10, 6, 3.6], [11, -3, 3]]) { p.each(x - r - 1, y - r * 1.3, x + r + 1, y + r + 1, (X, Y, sx, sy) => { const u = (X - x) / r, v = (Y - y) / r, w = Math.sqrt(Math.max(0, 1 - Math.max(v, v / 1.25) ** 2)); if (v > 1 || v < -1.25 || Math.abs(u) > w * (v < 0 ? 1 + v * 0.35 : 1)) return; const s = Math.abs(u - 0.25 * Math.sin(v * 2.4)) < 0.09; p.blendPx(sx, sy, v > 0.62 ? L[u < 0 ? 1 : 0] : s ? P[0] : u < -0.25 ? P[3] : u < 0.35 ? P[2] : P[1], 1); }); }
    return;
  }
  const ph = (f - 1) / 12, R = 21 * (1 + 0.025 * Math.sin(ph * TAU));
  p.each(-31, -31, 31, 31, (x, y, sx, sy) => {
    const d = Math.hypot(x, y); let best = -9, hit = null;
    for (let i = 0; i < 5; i++) { const a = i / 5 * TAU - Math.PI / 2 + 0.03 * Math.sin(ph * TAU), cx = Math.cos(a) * R * 0.62, cy = Math.sin(a) * R * 0.62, q = Math.hypot(x - cx, y - cy) / (R * 0.56), z = 1 - q + ((i * 2) % 5) * 0.02; if (q < 1 && z > best) { best = z; hit = [q, a, cx, cy]; } }
    if (hit) { const [q, a] = hit, u = (x * Math.cos(a) + y * Math.sin(a)) / (R * 1.18), v = Math.abs(-x * Math.sin(a) + y * Math.cos(a)); p.blendPx(sx, sy, q > 0.93 ? P[0] : v < 0.4 && u < 0.7 ? P[1] : mix(mix(P[1], P[2], clamp(u * 1.9)), P[3], clamp((u - 0.5) * 1.8 + (y < 0 ? 0.12 : 0))), 1); return; }
    if (d < 31) p.blendPx(sx, sy, P[2], 0.16 * (1 - d / 31) + (Math.abs(d - 29) < 0.6 ? 0.35 : 0));
  });
  for (let i = 0; i < 10; i++) { const a = (i / 10) * TAU + 0.15 * Math.sin(ph * TAU + i), r = 6.4 + (i % 2) * 2.4; p.line(Math.cos(a) * 1.5, Math.sin(a) * 1.5, Math.cos(a) * r, Math.sin(a) * r, G[0], 0.9); p.disc(Math.cos(a) * r, Math.sin(a) * r, 1.1, G[2], 1); }
  p.disc(0, 0, 2.2, G[1], 1); p.disc(-0.5, -0.5, 1, G[2], 1);
}
