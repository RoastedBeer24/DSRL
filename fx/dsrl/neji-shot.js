// 네지 리벳탄: 작고 단단한 초록 에너지탄. 오른쪽이 진행 방향.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL neji shot", desc: "A small hard green energy rivet with a white core and a short fading tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [24, 12], origin: [16, 6], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0e4a2a", "#1fa860", "#5cf0a0", "#d8ffe8", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -8, -3, 4, 3, (x, y) => {
    const ay = Math.abs(y);
    if (x >= 0) {
      const d = Math.hypot(x, y);
      if (d > 2.4) return;
      return [d < 1 + 0.4 * pulse ? WHITE : d < 1.7 ? C[3] : C[2], 1];
    }
    const q = -x / 8, h = 2.2 * (1 - q);
    if (ay > h) return;
    return [ay < 0.7 && q < 0.4 ? C[3] : q < 0.5 ? C[2] : C[1], Math.min(1, (1 - q) * 1.6)];
  });
}
