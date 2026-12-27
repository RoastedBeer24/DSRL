// 눈먼 가지의 예지 깃털(보스전 환경): 흰 매 깃 하나가 흔들리며 내려온다. 깃대에 금빛 눈이 박혀 있다. 주우면 탄이 갈 길이 잠깐 보인다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env plume", desc: "A white hawk feather with a golden eye mark swaying as it falls, dropping tiny gold motes.",
  tags: ["dsrl", "env", "loop"], size: [72, 88], density: 2, origin: [36, 44], duration: 1.6, loop: true, fps: 15, bg: "dark", options: {},
};
const W = ["#6a6a92", "#a8acd0", "#dfe4f8", "#ffffff"].map(hex), G = ["#8a5a1a", "#f0b83a", "#fff0b0"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, an = 0.5 + 0.28 * Math.sin(ph * TAU), c = Math.cos(an), n = Math.sin(an);
  p.each(-17, -21, 17, 21, (x, y, sx, sy) => {
    const u = -(y * c - x * n), v0 = x * c + y * n, v = v0 - 0.012 * u * u + 1.2;   // u: 깃 끝 쪽이 +, v: 옆
    if (u < -19 || u > 17) return;
    const k = (u + 13) / 30, w = k < 0 ? 0 : 6.6 * Math.sin(Math.min(1, k * 1.1) ** 0.7 * Math.PI * 0.94) ** 0.7;
    if (Math.abs(v) < 0.7 && u < 14) { p.blendPx(sx, sy, u < -12 ? W[1] : W[3], 1); return; }
    if (!(Math.abs(v) < w)) return;
    const barb = ((u * 0.9 - Math.abs(v) * 1.1) % 2.6 + 2.6) % 2.6 < 0.55, cut = Math.abs(((u - Math.abs(v)) + 60) % 11 - 5) < 0.7 && Math.abs(v) > w * 0.55;
    if (cut) return;
    const e = Math.hypot(v / 3.6, (u - 6) / 5.2);
    if (e < 1) { p.blendPx(sx, sy, e < 0.3 ? hex("#2a1030") : e < 0.62 ? G[1] : e < 0.82 ? G[2] : G[0], 1); return; }
    p.blendPx(sx, sy, u > 12 ? G[1] : barb ? W[1] : v < 0 ? W[3] : W[2], Math.abs(v) > w - 0.6 ? 0.85 : 1);
  });
  for (let i = 0; i < 5; i++) { const k = (rand(i, 1) + ph) % 1; p.disc((rand(i, 2) - 0.5) * 22 + 2 * Math.sin(k * 6 + i), 14 - k * 30, 0.7, G[2], Math.sin(k * Math.PI)); }
}
