// 엘리 모아 쏜 화살: 숲의 기운을 감은 굵은 빛 화살. 오른쪽이 진행 방향. 흰 심지의 긴 화살촉,
// 살대를 휘감아 도는 초록 빛 나선 두 줄, 뒤로 길게 옅어지는 잔광.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL elly charged arrow", desc: "A heavy charged arrow of light: long white-cored head, two green spiral ribbons winding around the shaft, long fading trail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [80, 28], origin: [52, 14], density: 2, duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a4a1a", "#3aa04a", "#9be86a", "#e8ffd0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  paint(p, -26, -7, 14, 7, (x, y) => {
    const ay = Math.abs(y);
    // 화살촉: 길고 뾰족한 마름모
    if (x >= 2 && x <= 13) {
      const w = x < 6 ? (x - 2) * 0.9 + 0.6 : (13 - x) * 0.55;
      if (ay > w) return;
      return [ay < w * 0.45 ? WHITE : ay < w * 0.8 ? C[3] : C[2], 1];
    }
    if (x > 2) return;
    const q = -x / 26;                                     // 0 촉 → 1 꼬리
    // 나선 두 줄
    const s1 = Math.sin(x * 0.55 + ph) * 3.6 * (1 - q * 0.5);
    const s2 = Math.sin(x * 0.55 + ph + Math.PI) * 3.6 * (1 - q * 0.5);
    const near = Math.min(Math.abs(y - s1), Math.abs(y - s2));
    // 살대 심지
    if (ay < 1.0) return [q < 0.5 ? WHITE : C[3], Math.min(1, (1 - q) * 1.4)];
    if (near < 0.75) return [C[2], Math.min(1, (1 - q) * 1.3)];
    if (ay < 2.0) return [C[1], Math.max(0, 0.6 - q * 0.6)];
  });
}
