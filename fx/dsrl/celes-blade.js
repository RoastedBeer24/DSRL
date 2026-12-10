// 셀레스 기본 사격: 빛으로 만든 작은 검(레이피어). 오른쪽이 진행 방향(칼끝).
// 은빛 칼날, 금색 코등이와 손잡이, 칼끝의 빛, 뒤로 옅게 끌리는 잔광.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes blade", desc: "A small flying rapier of light pointing right: silver blade, gold crossguard and grip, a glint at the tip, a faint trailing glow.",
  tags: ["dsrl", "projectile", "loop"],
  size: [30, 11], origin: [19, 5], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff", "#9aa6c8"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), ph = (t / meta.duration) * TAU;
  // 뒤로 끌리는 잔광
  const tail = 6 + Math.sin(ph) * 1.2;
  for (let x = -18; x > -18 - tail; x--) {
    const a = 1 - (-18 - x) / tail;
    p.dot(x, 0, C[2], a * 0.7);
  }
  // 손잡이(금)와 폼멜
  p.rect(-18, -0.5, 4, 1, C[1]);
  p.px(-19, -0.5, C[2]); p.px(-19, 0.5, C[1]);
  // 코등이: 세로로 넓게, 양 끝이 밝다
  for (let y = -3; y <= 3; y++) p.px(-13, y, Math.abs(y) === 3 ? C[2] : C[1]);
  p.px(-12, -1, C[2]); p.px(-12, 1, C[2]);
  // 칼날: 코등이에서 칼끝까지 가늘어진다. 가운데 줄은 희고, 가장자리는 은빛
  p.shade(-12, -1.6, 10, 1.6, (x, y) => {
    const ay = Math.abs(y);
    const h = x < 4 ? 1.5 : 1.5 * (10 - x) / 6;
    if (ay > h) return;
    if (ay < 0.6) return WHITE;
    return x > 3 ? C[3] : C[5];
  });
  // 칼날을 타고 흐르는 반짝임
  const s = -11 + ((t / meta.duration) * 20);
  if (s < 9) { p.px(s, -0.5, WHITE); p.light(s, 0, C[2], 0.8); }
  // 칼끝의 빛
  const k = 0.6 + 0.4 * Math.sin(ph * 2);
  p.glow(9, 0, 4, C[2], 0.45 * k);
  p.px(10, 0, C[4]);
}
