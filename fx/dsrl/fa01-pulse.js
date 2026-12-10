// FA-01 펄스탄: 작고 단단한 호박색 에너지탄. 오른쪽이 진행 방향. 둥근 머리에서 꼬리로 가늘어진다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 pulse", desc: "A small amber pulse round: a round pale head tapering into a short flickering orange tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [16, 8], origin: [11, 4], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), f = Math.floor((t / meta.duration) * 4) % 4;
  const tail = [8, 9.5, 8.5, 10][f];               // 꼬리 길이가 프레임마다 달라진다
  p.shade(-11, -4, 5, 4, (x, y, out) => {
    const ay = Math.abs(y);
    if (x >= 0) {                                   // 머리: 반지름 3 의 원
      const d = Math.hypot(x - 0.5, y);
      if (d > 3.1) return;
      return d < 1.5 ? WHITE : d < 2.4 ? C[3] : C[2];
    }
    const q = -x / tail;                            // 꼬리: 0(머리 쪽) → 1(끝)
    if (q > 1) return;
    const h = 3.0 * (1 - q) ** 0.8;
    if (ay > h) return;
    if (ay < h * 0.35 && q < 0.45) return C[3];
    if (q > 0.7) { out.a = 0.7; return C[0]; }
    return q < 0.35 ? C[2] : C[1];
  });
  p.glow(0.5, 0, 4, C[2], 0.5);
}
