// 떠도는 혼(저승 구역 환경): 푸른 흰빛의 둥근 넋에 아래로 두 갈래 꼬리가 하늘거린다. 적의 탄과 헷갈리지 않게 부드럽고 옅은 청록이다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env soul", desc: "A small drifting soul: a soft teal-white orb with a sleepy face hint and a swaying wisp tail trailing upward.",
  tags: ["dsrl", "env", "loop"], size: [44, 60], density: 2, origin: [22, 38], duration: 1, loop: true, fps: 16, bg: "dark", options: {},
};
const C = ["#1e7a80", "#4ad0c0", "#b0fff0"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-10, -18, 10, 9, (x, y, sx, sy) => {
    const v = clamp(-y / 17), sway = 3.4 * v * Math.sin(ph * TAU - v * 4.2), w = 6 * Math.pow(1 - v, 0.8) * (y > 0 ? Math.sqrt(clamp(1 - (y / 6) ** 2)) : 1);
    const d = Math.abs(x - sway) / Math.max(0.01, w);
    if (w < 0.3 || d > 1) return;
    const k = clamp(1 - d) * (1 - v * 0.6);
    p.blendPx(sx, sy, k > 0.62 ? mix(C[2], WHITE, (k - 0.62) * 2) : k > 0.28 ? mix(C[1], C[2], (k - 0.28) * 2.6) : mix(C[0], C[1], k * 3.4), clamp(0.35 + k * 1.4) * (1 - v * 0.55));
  });
  for (const s of [-1, 1]) p.line(s * 2.6 - 0.9, 0.2, s * 2.6 + 0.9, 0.2, C[0], 0.95);   // 감은 눈
  for (let i = 0; i < 3; i++) { const u = (ph + i / 3) % 1; p.disc(Math.sin(i * 2.1 + u * 3) * 6, -6 - u * 11, 0.7 * (1 - u) + 0.2, C[2], 1 - u); }
}
