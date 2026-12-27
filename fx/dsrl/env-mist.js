// 세계수의 숲의 포자 안개(보스전 환경): 주머니가 터진 자리에 남는 연둣빛 안개. 안에서는 탄이 느려진다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env mist", desc: "A round cloud of glowing green spores, soft billows turning slowly with bright floating seeds.",
  tags: ["dsrl", "env", "loop"], size: [192, 192], density: 2, origin: [96, 96], duration: 2.0, loop: true, fps: 10, bg: "dark", options: {},
};
const C = ["#2f8a5a", "#74d880", "#d0ffa0", "#fbffe0"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-46, -46, 46, 46, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x), w = 40 + 2.4 * Math.sin(a * 7 + ph * TAU) + 1.6 * Math.sin(a * 11 - ph * TAU);
    if (d > w + 3) return;
    const n = 0.5 + 0.25 * Math.sin(x / 7 + 2 * Math.sin(y / 11 + ph * TAU)) + 0.25 * Math.sin(y / 6 - 2 * Math.sin(x / 9 - ph * TAU)), e = clamp((w - d) / 9);
    p.blendPx(sx, sy, n > 0.62 ? C[2] : n > 0.36 ? C[1] : C[0], (0.30 + 0.34 * n) * e + (Math.abs(d - w) < 1 ? 0.85 : 0));
  });
  for (let i = 0; i < 22; i++) { const a = rand(i, 1) * TAU + ph * TAU * (i % 2 ? 0.12 : -0.12) * 0, r = 38 * Math.sqrt(rand(i, 2)), k = Math.sin((ph + rand(i, 3)) * TAU) * 0.5 + 0.5; p.disc(Math.cos(a) * r, Math.sin(a) * r - 2 * Math.sin((ph + rand(i, 4)) * TAU), 0.8 + 0.5 * k, i % 3 ? C[3] : WHITE, 0.35 + 0.6 * k); }
}
