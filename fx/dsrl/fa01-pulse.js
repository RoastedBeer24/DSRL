// FA-01 펄스탄: 작고 단단한 호박색 에너지탄. 오른쪽이 진행 방향. 둥근 머리에서 꼬리로 가늘어진다.
// 머리는 흰 심지 → 연노랑 → 호박색 테의 둥근 알, 꼬리는 위아래 대칭으로 가늘어지며 진짜 알파로 매끈하게 옅어진다.
// 움직임은 머리 밝기의 은은한 맥동뿐이다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 pulse", desc: "A small clean amber pulse round: a round white-cored head tapering into a smooth fading tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [32, 16], origin: [22, 8], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 1 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -11, -4, 5, 4, (x, y) => {
    const ay = Math.abs(y);                                 // 가운데 두 줄: 0.5
    const d = Math.hypot(Math.max(0, x - 0), y);            // 머리 중심 (0, 0), 뒤쪽은 꼬리로 이어진다
    if (x >= 0) {
      if (d > 3) return;
      return [d < 1.3 + 0.4 * pulse ? WHITE : d < 2.2 ? C[3] : C[2], 1];
    }
    const q = -x / 11;                                      // 꼬리 0(머리 쪽) → 1
    const h = 3 * (1 - q);
    if (ay > h) return;
    const v = ay / h;
    const c = v < 0.4 && q < 0.35 ? C[3] : q < 0.45 ? C[2] : C[1];
    return [c, Math.min(1, (1 - q) * 1.6)];
  });
}
