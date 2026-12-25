// 마린 작살: 물로 빚은 짧은 작살. 오른쪽이 진행 방향. 뾰족한 촉(흰 심지 → 물빛) 뒤로 가는 자루와 물방울 꼬리.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL marin harpoon", desc: "A short harpoon of water: white-cored pointed tip, thin shaft, fading droplet tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 16], origin: [24, 8], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#103a6b", "#1f7fc0", "#4fd0e8", "#c8f6ff", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -12, -4, 6, 4, (x, y) => {
    const ay = Math.abs(y);
    if (x >= 0) {                                   // 촉: 앞으로 뾰족한 삼각
      const h = 2.6 * (1 - x / 5.5);
      if (ay > h) return;
      const v = ay / Math.max(0.01, h);
      return [v < 0.35 ? WHITE : v < 0.7 ? C[3] : C[2], 1];
    }
    if (x >= -3 && ay <= 3.2 + x * 0.4 && ay > 1.2) return [C[2], 0.9];   // 갈고리 미늘
    const q = -x / 12, h = 1.3 * (1 - q * 0.6);
    if (ay > h) return;
    const c = ay < 0.6 && q < 0.5 ? C[3] : q < 0.6 ? C[2] : C[1];
    return [c, Math.min(1, (1 - q) * 1.5) * (0.85 + 0.15 * pulse)];
  });
}
