// 포자 주머니(숲 구역 환경): 잎 두 장에 감싸인 초록 꼬투리가 숨 쉬듯 부풀고, 반투명한 배 속에서 연둣빛 포자가 떠다닌다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env pod", desc: "A breathing green seed pod cupped by two leaves, its translucent belly glowing with drifting lime spores.",
  tags: ["dsrl", "env", "loop"], size: [76, 76], density: 2, origin: [38, 38], duration: 1.4, loop: true, fps: 15, bg: "dark", options: {},
};
const L = ["#17432e", "#2f7a42", "#6cc05a", "#c4f08a"].map(hex), Y = ["#8ad84a", "#e6ff9a"].map(hex);
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, br = 1 + 0.05 * Math.sin(ph * TAU), R = 11 * br;
  // 줄기와 덩굴손
  p.line(0, -10, 0.6, -16, L[1], 1); p.line(0.7, -10, 1.3, -16, L[2], 1);
  p.arc(4.2, -15, 3, 0.9, Math.PI * 0.9, Math.PI * 2.2, L[2], 1);
  // 꼬투리
  p.each(-14, -14, 14, 14, (x, y, sx, sy) => {
    const d = Math.hypot(x, y * (y < 0 ? 0.92 : 1.02)) / R;
    if (d > 1) return;
    const l = 0.62 - x / R * 0.3 - y / R * 0.34, rib = Math.abs(Math.sin(Math.atan2(y + 15, x) * 9)) < 0.16;
    if (d > 0.9) { p.blendPx(sx, sy, L[0], 1); return; }
    const belly = clamp(1 - Math.hypot(x / 7, (y - 1) / 7.5));
    let c = l > 0.74 ? L[3] : l > 0.46 ? L[2] : L[1];
    if (rib && belly < 0.2) c = L[1];
    p.blendPx(sx, sy, belly > 0 ? mix(c, Y[1], clamp(belly * 1.3)) : c, 1);
  });
  for (let i = 0; i < 6; i++) {   // 속의 포자
    const a = i * 1.7 + ph * TAU * (i % 2 ? 1 : -1), r = 2 + (i % 3) * 1.6;
    p.disc(Math.cos(a) * r, 1 + Math.sin(a) * r, 0.9, i % 2 ? WHITE : Y[0], 0.95);
  }
  p.disc(-4.4, -5.6, 1.7, WHITE, 0.6);
  // 감싼 잎
  for (const s of [-1, 1]) p.each(-16, -4, 16, 15, (x, y, sx, sy) => {
    const X = x * s, u = (y + 3) / 16;
    if (u < 0 || u > 1) return;
    const out = 14.2 * Math.sqrt(1 - (u - 0.42) ** 2 * 1.7) * (u > 0.8 ? 1 - (u - 0.8) * 3.4 : 1) * (0.5 + 0.5 * Math.min(1, u * 4)), inn = 6.5 + 4.6 * (1 - u) ** 0.7 - (u > 0.55 ? (u - 0.55) * 16 : 0);
    if (X < inn || X > out) return;
    p.blendPx(sx, sy, out - X < 0.9 || X - inn < 0.7 ? L[0] : Math.abs((X - inn) / (out - inn) - 0.5) < 0.12 ? L[3] : s < 0 ? L[2] : L[1], 1);
  });
}
