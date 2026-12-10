// 셀레스 반사 화살: 방패가 막은 탄이 되돌아가는 작은 빛 화살. 오른쪽이 진행 방향.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes bolt", desc: "A small arrow of reflected light: white chevron head, short gold dashes behind.",
  tags: ["dsrl", "projectile", "loop"],
  size: [18, 8], origin: [13, 4], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), f = Math.floor((t / meta.duration) * 4) % 4;
  // 화살촉
  p.shade(-3, -3, 4, 3, (x, y) => {
    const ay = Math.abs(y), d = 3.5 - x;       // 끝에서의 거리
    if (d < 0 || ay > d * 0.5 + 0.1) return;
    if (d > 4.5 && ay < 1) return;             // 뒤쪽을 파내 쐐기 모양으로
    return ay < 0.6 && d < 4 ? WHITE : C[2];
  });
  // 자루와 꼬리
  for (let x = -8; x <= -1; x++) { p.px(x, -0.5, x > -5 ? C[3] : C[2]); p.px(x, 0.5, x > -5 ? C[2] : C[1]); }
  const tx = -10 - (f % 2);
  p.px(tx, -0.5, C[1]); p.px(tx - 1, 0.5, C[1]); if (f < 2) p.px(tx - 2, -0.5, C[0]);
  p.glow(1, 0, 4, C[2], 0.5);
}
