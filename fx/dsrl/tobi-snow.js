// 토비 눈뭉치 편지: 편지를 꼭꼭 뭉쳐 넣은 눈뭉치. 오른쪽이 진행 방향. 흰 눈덩이에 하늘빛 그늘, 가운데 붉은 봉인 한 점,
// 뒤로 반짝이는 눈가루가 흩날린다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL tobi snow letter", desc: "A small snowball with a red wax seal, pale blue shading and a sparkling powder-snow trail.",
  tags: ["dsrl", "projectile", "ice", "loop"],
  size: [16, 10], origin: [10, 5], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a3a6a", "#5a9ad8", "#bfe8ff", "#f4fbff", "#ff5a6a"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  paint(p, -10, -5, 6, 5, (x, y) => {
    const d = Math.hypot(x, y);
    if (d <= 3.8) {
      if (Math.abs(x + 0.5) < 0.6 && Math.abs(y - 0.5) < 0.6) return [C[4], 1];      // 봉인
      const e = Math.hypot(x - 1.0, y + 1.0);
      if (e < 1.6) return [WHITE, 1];
      if (x + y < 1.5) return [C[3], 1];
      return [d < 3 ? C[2] : C[1], 1];
    }
    if (x > -2) return;
    // 눈가루: 반짝이는 낱알이 뒤로 흘러간다 (흐름은 한 주기에 한 칸씩)
    const xi = Math.floor(x), yi = Math.floor(y);
    const s = (xi * 7 + yi * 13 + Math.floor(k * 3) * 5) & 7;
    const q = -x / 10;
    if (Math.abs(y) > 3.2 * (1 - q) + 0.5) return;
    if (yi === -1 || yi === 0) { if (q < 0.55) return [C[2], (1 - q) * 0.7]; }
    if (s === 0) return [WHITE, 1 - q];
    if (s === 3) return [C[2], (1 - q) * 0.8];
  });
}
