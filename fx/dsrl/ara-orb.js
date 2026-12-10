// 아라 불꽃 구슬: 해태가 머금었다 뱉는 둥근 불 구슬. 오른쪽이 진행 방향. 흰 심지 → 금빛 → 주홍 → 진홍 테의 둥근 알,
// 뒤로 일렁이는 짧은 불꼬리가 달린다. 꼬리는 위아래로 흔들리며 진짜 알파로 옅어진다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL ara orb", desc: "A round crimson-gold fire bead with a white core and a short flickering flame tail.",
  tags: ["dsrl", "projectile", "fire", "loop"],
  size: [16, 10], origin: [10, 5], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#5a0a14", "#c02a1a", "#ff7a3a", "#ffe0a0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  paint(p, -10, -5, 6, 5, (x, y) => {
    const d = Math.hypot(x, y);
    if (d <= 4.0) {
      // 빛은 왼쪽 위에서: 심지를 조금 앞쪽 위로
      const e = Math.hypot(x - 0.6, y + 0.6);
      if (e < 1.3 + 0.5 * pulse) return [WHITE, 1];
      if (e < 2.4) return [C[3], 1];
      if (d < 3.3) return [C[2], 1];
      return [C[1], 1];
    }
    if (x > 0) return;
    // 불꼬리: 뒤로 갈수록 가늘고 옅다. 가운데 줄이 흔들린다
    const q = -x / 10;
    const cy = Math.sin(ph * 2 + q * 5) * 1.3 * q;
    const h = 3.2 * (1 - q) + 0.3;
    const v = Math.abs(y - cy) / h;
    if (v > 1) return;
    const c = v < 0.35 && q < 0.4 ? C[3] : v < 0.7 && q < 0.7 ? C[2] : C[1];
    return [c, Math.min(1, (1 - q) * 1.5)];
  });
}
