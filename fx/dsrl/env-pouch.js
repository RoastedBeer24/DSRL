// 복주머니(장터 구역 환경): 붉은 비단 주머니에 금실 매듭과 술, 가운데 금빛 복 무늬. 끈에 매달린 듯 살랑인다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env pouch", desc: "A red silk fortune pouch with a gathered neck, gold cord, tassels and a gold flower emblem, swaying with a twinkle.",
  tags: ["dsrl", "env", "loop"], size: [72, 80], density: 2, origin: [36, 42], duration: 1.2, loop: true, fps: 15, bg: "dark", options: {},
};
const R = ["#6a1024", "#b81e34", "#ec4a4a", "#ff9a86"].map(hex), G = ["#a86a14", "#f4bc3a", "#fff2b4"].map(hex), B = hex("#2a6ad0");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, sw = Math.sin(ph * TAU) * 0.9;
  // 몸통
  p.each(-14, -8, 14, 14, (x, y, sx, sy) => {
    const v = (y + 6) / 18, w = 12.4 * Math.sqrt(clamp(1 - (v * 1.9 - 1.05) ** 2 / 1.12)), xx = x - sw * v * 0.6;
    if (v < 0 || v > 1.04 || Math.abs(xx) > w) return;
    const u = xx / w, e = w - Math.abs(xx), fold = Math.sin(u * 7 + v * 1.2) * 0.12 * (1 - v);
    const l = 0.62 - u * 0.3 - v * 0.26 + fold;
    p.blendPx(sx, sy, e < 0.9 || v > 0.99 ? R[0] : l > 0.72 ? R[3] : l > 0.46 ? R[2] : l > 0.2 ? R[1] : R[0], 1);
  });
  // 주둥이 주름
  p.each(-9, -14, 9, -5, (x, y, sx, sy) => {
    const v = (y + 14) / 8, w = 4 + 4.4 * (1 - v) ** 1.5, rim = -13.2 + 0.9 * Math.sin(x * 1.9);
    if (y < rim || Math.abs(x) > w || y > -5.6) return;
    const s = Math.sin(x * 2.3);
    p.blendPx(sx, sy, y < rim + 1 ? R[3] : s > 0.3 ? R[2] : s > -0.5 ? R[1] : R[0], 1);
  });
  // 끈과 매듭
  p.rect(-4.8, -7, 9.6, 2, G[1], 1); p.rect(-4.8, -7, 9.6, 0.7, G[2], 1); p.rect(-4.8, -5.5, 9.6, 0.6, G[0], 1);
  for (const s of [-1, 1]) {
    p.ring(s * 6.6, -6.4, 2.2, 1.1, G[1], 1);
    const x1 = s * 9 + sw * 1.6, y1 = 3.6;
    p.line(s * 5.6, -5, x1, y1, G[1], 1); p.line(s * 5.6 + 0.6, -5, x1 + 0.6, y1, G[0], 1);
    p.rect(x1 - 1, y1, 2.2, 1.4, B, 1);
    for (let i = -1; i <= 1; i++) p.line(x1 + i * 0.7, y1 + 1.4, x1 + i * 1.1 + sw * 0.8, y1 + 5.4, i ? G[1] : G[2], 1);
  }
  // 금빛 꽃무늬
  const cx = sw * 0.3, cy = 4.4;
  for (let i = 0; i < 5; i++) { const a = -TAU / 4 + i * TAU / 5; p.disc(cx + Math.cos(a) * 2.9, cy + Math.sin(a) * 2.9, 1.75, G[1], 1); p.disc(cx + Math.cos(a) * 2.7 - 0.3, cy + Math.sin(a) * 2.7 - 0.4, 0.8, G[2], 1); }
  p.disc(cx, cy, 1.4, R[1], 1);
  p.disc(-5.6, -0.6, 1.5, WHITE, 0.45);   // 비단 윤기
  const k = Math.max(0, Math.sin(ph * TAU));
  if (k > 0) { p.line(6 - 3 * k, 0, 6 + 3 * k, 0, WHITE, k); p.line(6, -3 * k, 6, 3 * k, WHITE, k); }
}
