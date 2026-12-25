// 페이지 깃펜: 별빛 잉크를 머금은 깃펜. 오른쪽이 진행 방향. 금빛 펜촉, 흰 깃대, 보랏빛 깃털,
// 뒤로 잉크 방울 자국이 옅게 남는다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL page quill", desc: "A flying quill pen: golden nib, white shaft, violet feather vanes and a faint ink trail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [40, 16], origin: [24, 8], density: 2, duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#24164a", "#5a3a9a", "#a08aff", "#e8e0ff", "#ffd76a"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, glint = Math.floor(k * 4);
  paint(p, -12, -4, 8, 4, (x, y) => {
    const xi = Math.floor(x), yi = Math.floor(y);
    // 펜촉: 앞 끝이 뾰족한 금빛, 반짝임이 펜촉을 따라 지나간다
    if (xi >= 3 && xi <= 6) {
      if (yi === 0 || (yi === -1 && xi <= 4)) return [xi === 3 + glint % 4 ? WHITE : C[4], 1];
      return;
    }
    // 깃대
    if (xi >= -9 && xi <= 2 && yi === 0) return [xi > -2 ? WHITE : C[3], 1];
    // 깃털: 깃대 위쪽은 넓고, 아래쪽은 좁다. 결마다 밝기가 다르다
    if (xi >= -8 && xi <= 1) {
      const u = (xi + 8) / 9;                           // 0 뒤 → 1 앞
      const up = 2.6 * Math.sin(u * Math.PI) + 0.4, dn = 1.4 * Math.sin(u * Math.PI);
      if (yi < 0 && -yi <= up) return [yi === -1 ? C[3] : -yi >= up - 0.6 ? C[1] : C[2], 1];
      if (yi > 0 && yi <= dn) return [C[1], 1];
      return;
    }
    // 잉크 자국
    if (xi < -9 && yi === 0) {
      const q = (-xi - 9) / 3;
      return [C[1], Math.max(0, 0.7 - q * 0.6)];
    }
  });
}
