// FA-01 펄스탄: 작고 단단한 호박색 에너지탄. 오른쪽이 진행 방향.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 pulse", desc: "A small hard amber pulse round: pale core, amber shell, a short dark-orange exhaust.",
  tags: ["dsrl", "projectile", "loop"],
  size: [16, 8], origin: [11, 4], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), f = Math.floor((t / meta.duration) * 4) % 4;
  p.shade(-7, -3, 4, 3, (x, y, out) => {
    const ay = Math.abs(y);
    // 앞은 둥글고 뒤는 각진 캡슐
    const h = x > 1 ? Math.sqrt(Math.max(0, 6.25 - (x - 1) * (x - 1) * 1.1)) : 2.5;
    if (x < -5 || ay > h) return;
    if (ay < 1 && x > -2 && x < 2.6) return x > 0 ? WHITE : C[3];
    if (x < -3) return C[1];
    return ay > 1.6 || x > 2.6 ? C[2] : C[3];
  });
  // 배기: 프레임마다 깜빡인다
  const e = [0, 1, 0, 2][f];
  p.px(-6.5, -0.5, C[1]); p.px(-6.5, 0.5, C[1]);
  p.px(-7.5 - e, -0.5, C[0]); p.px(-7.5 - (e ? 0 : 1), 0.5, C[0]);
  p.glow(0, 0, 4, C[2], 0.5);
}
