// 시페르비아: 티아라의 광휘 모으기 (1.1초. 게임이 sp 로 예고 시간에 맞춘다). 원점이 티아라 보석.
// 푸른 마름모 보석이 맺히고, 바깥에서 빛살이 모여들며 점점 밝아지다가 끝에 하얗게 번쩍인다.
import { fit, ease, WHITE, clamp, rand, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia tiara charge", desc: "A blue diamond gem forms, light streaks gather inward, brightening until a white flash.",
  tags: ["dsrl", "charge", "telegraph", "one-shot"], size: [128, 128], density: 2, origin: [64, 64], duration: 1.1, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a2460", "#2a6ad0", "#6ab8ff", "#cfe0ff", "#e8c060"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const s = 2 + 4 * ease.outCubic(clamp(k / 0.5)), end = clamp((k - 0.88) / 0.12);
  // 마름모 보석
  p.poly([[0, -s * 1.5], [s, 0], [0, s * 1.5], [-s, 0]], end > 0 ? WHITE : C[2], 1);
  p.poly([[0, -s * 0.8], [s * 0.45, 0], [0, s * 0.3], [-s * 0.45, 0]], C[3], 0.9);
  p.glow(0, 0, 5 + 8 * k, C[2], 0.3 + 0.5 * k);
  // 모여드는 빛살
  for (let i = 0; i < 14; i++) {
    const q = (k * 2.2 + rand(i, 1)) % 1, th = rand(i, 2) * TAU, r0 = 30 * (1 - q) + 4;
    const x0 = Math.cos(th) * r0, y0 = Math.sin(th) * r0, x1 = Math.cos(th) * (r0 + 5), y1 = Math.sin(th) * (r0 + 5);
    p.line(x0, y0, x1, y1, i % 3 ? C[3] : C[4], Math.sin(q * Math.PI) * clamp(k / 0.2));
  }
  // 네 갈래 빛
  const L = 4 + 18 * k * k;
  for (let i = -L; i <= L; i++) { const f = 1 - Math.abs(i) / (L + 1); p.blend(i, 0, C[3], f * 0.8 * k); p.blend(0, i, C[3], f * 0.8 * k); }
  if (end > 0) { p.glow(0, 0, 14, WHITE, end); p.circle(0, 0, 6 * end, WHITE, 1); }
}
