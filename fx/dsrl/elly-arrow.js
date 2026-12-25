// 엘리 화살: 숲빛을 머금은 가는 화살. 오른쪽이 진행 방향. 흰 화살촉, 연한 나무 살대, 초록 잎 깃,
// 뒤로 연둣빛 잔광이 옅게 남는다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL elly arrow", desc: "A slim elven arrow: white glinting head, pale shaft, green leaf fletching and a faint green trail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [44, 16], origin: [28, 8], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a4a1a", "#3aa04a", "#9be86a", "#e8ffd0", "#d8c090"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, glint = k < 0.5;
  paint(p, -14, -4, 8, 4, (x, y) => {
    const xi = Math.floor(x), yi = Math.floor(y), ay = yi < 0 ? -yi - 1 : yi;   // ay: 가운데 줄 0 (yi -1, 0 이 가운데 두 줄)
    // 화살촉: 앞으로 뾰족한 세모
    if (xi >= 3 && xi <= 7) {
      const w = (7 - xi) * 0.5;
      if (yi === 0) return [glint || xi > 5 ? WHITE : C[3], 1];
      if (ay <= w && yi !== 0) return [C[3], 1];
      return;
    }
    // 살대
    if (xi >= -9 && xi <= 2) return yi === 0 ? [xi > -1 ? C[3] : C[4], 1] : null;
    // 잎 깃: 위아래로 비스듬한 잎 두 장
    if (xi >= -13 && xi <= -10) {
      const u = (xi + 13) / 3;
      if (yi === 0) return [C[2], 1];
      if (ay === 1 && u < 0.9) return [C[1], 1];
      if (ay === 2 && u < 0.4) return [C[1], 0.8];
      return;
    }
    if (xi < -13 && yi === 0) return [C[2], 0.4];
  });
}
