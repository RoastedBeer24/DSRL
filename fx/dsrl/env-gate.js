// 균열의 근원의 틈새 문(보스전 환경): 세로로 선 틈. 검은 속에 별가루가 빨려 들고 보랏빛 테가 일렁인다. 한쪽으로 들어가면 맞은편으로 나온다.
import { clamp, mix, hex, rand, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env gate", desc: "An upright rift doorway: black starry inside, two rippling violet rims and motes drawn inward.",
  tags: ["dsrl", "env", "loop"], size: [72, 108], density: 2, origin: [36, 54], duration: 1.2, loop: true, fps: 20, bg: "dark", options: {},
};
const V = ["#2a1050", "#6a2ac8", "#b47aff", "#ecd8ff"].map(hex), B = hex("#06030e"), B2 = hex("#1c0c38");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, RX = 11, RY = 22;
  p.each(-17, -26, 17, 26, (x, y, sx, sy) => {
    const a = Math.atan2(y / RY, x / RX), w = 1 + 0.06 * Math.sin(a * 5 + ph * TAU) + 0.04 * Math.sin(a * 9 - ph * TAU * 2), d = Math.hypot(x / RX, y / RY) / w;
    if (d < 0.8) { const s = 0.5 + 0.5 * Math.sin(a * 2 + d * 9 + ph * TAU); p.blendPx(sx, sy, mix(B, B2, s * d * 1.2), 0.94); return; }
    if (d < 0.93) { p.blendPx(sx, sy, mix(V[1], V[2], clamp((d - 0.8) / 0.13)), 1); return; }
    if (d < 1.03) { p.blendPx(sx, sy, 0.5 - Math.sin(a + 0.8) * 0.5 > 0.45 ? WHITE : V[3], 1); return; }
    if (d < 1.42) p.blendPx(sx, sy, V[1], 0.7 * (1 - (d - 1.03) / 0.39) ** 2 * (0.7 + 0.3 * Math.sin(a * 6 - ph * TAU * 2)));
  });
  for (let i = 0; i < 12; i++) {   // 빨려 드는 별가루
    const k = (rand(i, 1) + ph) % 1, a = rand(i, 2) * TAU + k * 1.4, r = 1.5 * (1 - k) + 0.1;
    p.disc(Math.cos(a) * RX * r, Math.sin(a) * RY * r, 0.5 + 0.5 * (1 - k), k > 0.4 ? WHITE : V[3], Math.sin(k * Math.PI));
  }
}
