// 검은 구멍: 왼쪽 칸은 도는 빛 소용돌이(회색 농담, 게임이 보라·금을 곱하고 돌린다), 오른쪽 칸은 가장자리가 부드러운 검은 속.
import { clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-hole", desc: "Black hole in two cells: a grey accretion swirl to tint and spin, and the soft-edged black core.",
  tags: ["dsrl", "strip"], size: [256, 128], origin: [128, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
const grey = (k) => { const g = Math.round(255 * clamp(k)); return (g << 16) | (g << 8) | g; };
export function draw(p) {
  // 구멍 반지름 = 칸 반지름의 절반(32)
  p.each(-128, -64, 128, 64, (x, y, sx, sy) => {
    if (x >= 0) { const d = Math.hypot(x - 64, y); if (d < 33) p.blendPx(sx, sy, 0x0a0410, clamp((33 - d) * 0.7)); return; }
    const X = x + 64, r = Math.hypot(X, y), a = Math.atan2(y, X); if (r > 62 || r < 26) return;
    const q = (r - 32) / 30, arm = 0.5 + 0.5 * Math.cos(3 * a + 5.2 * Math.log(r / 20)), fine = 0.5 + 0.5 * Math.cos(11 * a + 13 * Math.log(r / 20));
    const rim = Math.exp(-(((r - 33) / 1.5) ** 2)) * (0.7 + 0.3 * Math.cos(a - 0.8)), sw = q < 0 ? 0 : (1 - q) ** 1.1 * (0.3 + 0.9 * arm ** 2) * (0.65 + 0.35 * fine);
    const k = Math.max(rim, sw); if (k > 0.02) p.blendPx(sx, sy, grey(0.6 + 0.4 * k + 0.4 * rim), clamp(k));
  });
}
