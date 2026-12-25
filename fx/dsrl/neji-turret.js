// 네지 포탑: 놋쇠 받침 위의 둥근 포대. 가운데 초록 유리 렌즈가 빛나며 맥동한다. 포신은 위를 향한다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL neji turret", desc: "A tiny brass clockwork turret with a glowing green glass lens and an upward barrel.",
  tags: ["dsrl", "object", "loop"],
  size: [28, 32], origin: [14, 18], density: 2, duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a2410", "#8a5a24", "#d9a443", "#7dffb0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  const ga = k * Math.PI * 2;
  paint(p, -7, -9, 7, 7, (x, y) => {
    const d = Math.hypot(x, y);
    if (d < 1.4 + 0.5 * pulse) return [WHITE, 1];             // 렌즈 심지
    if (d < 2.8) return [C[3], 1];
    if (Math.abs(x) <= 1 && y < -2 && y >= -8) return [x === 0 ? C[2] : C[1], 1];   // 포신
    if (d < 5.2) return [d < 4.2 ? C[2] : C[1], 1];           // 포대
    if (d < 6.6) {                                           // 돌아가는 톱니 테
      const a = Math.atan2(y, x) - ga;
      return Math.cos(a * 8) > 0 ? [C[1], 1] : [C[0], 0.9];
    }
  });
}
