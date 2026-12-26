// 무쇠 사슬: 옆으로 누운 고리와 모로 선 고리가 번갈아 물린다. 가로로 끝이 이어진다 (화면 32마다 고리 두 쌍).
import { fit, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-chain", desc: "A heavy iron chain: flat links alternating with edge-on links, rust-red glints. Tiles along x.",
  tags: ["dsrl", "strip", "tile"], size: [128, 24], origin: [64, 12], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#0c080c", "#3a333c", "#7a7280", "#cfc6d2", "#ff5a6a"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  p.each(-64, -12, 64, 12, (x, y, sx, sy) => {
    const u = ((x + 64) % 32 + 32) % 32, v = y + 0.5;
    // 누운 고리: 가운데 u=8, 반길이 10, 반폭 7 (속이 빈 알약꼴)
    const cap = (cx, hl, r) => { const dx = Math.max(0, Math.abs(((u - cx + 48) % 32) - 16) - hl); return Math.hypot(dx, v) - r; };
    const flat = Math.abs(cap(8, 5, 6)) - 2.2, edge = cap(24, 7.5, 2.4);
    const paint = (d, l) => p.blendPx(sx, sy, d > -0.9 ? C[0] : l > 0.72 ? C[3] : l > 0.38 ? C[2] : C[1], 1);
    if (edge < 0) return paint(edge, 0.62 - v * 0.2);
    if (flat < 0) { paint(flat, 0.55 - v * 0.055 + (Math.abs(cap(8, 5, 6) + 0.6) < 0.8 ? 0.15 : 0)); return; }
    const g = clamp(1 - Math.min(edge, flat) / 2.4); if (g > 0) p.blendPx(sx, sy, C[4], g * 0.2);
  });
}
