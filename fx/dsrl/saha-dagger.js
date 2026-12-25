// 사하 던지는 단검: 곧게 날아가는 가는 단검. 오른쪽이 진행 방향. 흰 심지의 금빛 날, 짧은 손잡이, 뒤로 옅은 꼬리.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL saha dagger", desc: "A thin thrown dagger of golden light with a white edge, a small guard and a short fading trail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [32, 14], origin: [18, 6], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#5a2e0a", "#c0761a", "#ffc24a", "#fff0c0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, glint = Math.round(2 * (0.5 - 0.5 * Math.cos(k * Math.PI * 2)));
  paint(p, -9, -3, 7, 3, (x, y) => {
    const xi = Math.floor(x), yi = Math.floor(y), ay = Math.abs(yi);
    // 날: 가운데 줄은 흰 심지, 위아래 줄은 금빛. 끝은 한 줄로 뾰족하다
    if (xi >= 0 && xi <= 6) {
      if (yi === 0) return [xi <= 2 + glint ? WHITE : C[3], 1];
      if (ay === 1 && xi <= 4) return [C[2], 1];
      return;
    }
    if (xi === -1) return ay <= 2 ? [ay === 2 ? C[1] : C[2], 1] : null;   // 코등이
    if (xi >= -4) return yi === 0 ? [C[1], 1] : null;                     // 손잡이
    if (yi !== 0) return;                                                  // 꼬리
    const q = (-xi - 5) / 4;
    return [C[2], Math.max(0, 0.55 - q * 0.5)];
  });
}
