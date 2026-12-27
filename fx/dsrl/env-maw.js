// 삼켜진 갈래의 삼킨 자리(보스전 환경): 탄을 삼키는 작은 검은 구멍. 소용돌이 팔이 안으로 감기고 둘레에 바랜 금빛 이빨이 돈다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env maw", desc: "A small black hole with inward spiral arms, a violet accretion rim and a ring of dull gold fangs.",
  tags: ["dsrl", "env", "loop"], size: [160, 160], density: 2, origin: [80, 80], duration: 1.6, loop: true, fps: 15, bg: "dark", options: {},
};
const V = ["#180a30", "#4a1e8a", "#9a5af0", "#e4ccff"].map(hex), G = ["#5a4422", "#b89850", "#f0dca0"].map(hex), B = hex("#030108");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-38, -38, 38, 38, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    if (d < 14.5) { p.blendPx(sx, sy, d < 12 ? B : mix(B, V[1], (d - 12) / 2.5), 1); return; }
    if (d < 17.2) { p.blendPx(sx, sy, d < 15.6 ? V[3] : V[2], 1); return; }
    if (d > 37) return;
    const s = Math.sin(a * 3 + Math.log(d) * 7 + ph * TAU), f = (1 - (d - 17) / 20);
    if (s > 0.2) p.blendPx(sx, sy, mix(V[1], V[2], s * f), clamp((s - 0.2) * 1.4) * f * 0.9);
    else p.blendPx(sx, sy, V[0], 0.4 * f);
  });
  for (let i = 0; i < 8; i++) {   // 안쪽을 문 이빨
    const a = (i / 8 - ph / 8) * TAU, c = Math.cos(a), n = Math.sin(a);
    p.each(-20, -20, 20, 20, (x, y, sx, sy) => { const u = x * c + y * n, v = -x * n + y * c; if (u < 9.5 || u > 16.5) return; const w = 2.6 * (u - 9.5) / 7; if (Math.abs(v) < w) p.blendPx(sx, sy, v < -w * 0.3 ? G[2] : v < w * 0.4 ? G[1] : G[0], 1); });
  }
  for (let i = 0; i < 10; i++) { const k = (rand(i, 1) + ph) % 1, a = rand(i, 2) * TAU + k * 3, r = 36 - 21 * k; p.disc(Math.cos(a) * r, Math.sin(a) * r, 0.7, WHITE, Math.sin(k * Math.PI)); }
}
