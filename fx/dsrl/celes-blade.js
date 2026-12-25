// 셀레스 기본 사격: 검 모양으로 뭉친 빛의 투사체. 오른쪽이 진행 방향(칼끝).
// 칼날·코등이·손잡이·폼멜을 픽셀 격자 위에 좌우 대칭으로 또렷하게 찍고, 한 덩어리의 빛으로 칠한다(재질 구분 없음):
// 가장자리에서 안쪽으로 금빛 → 연금빛 → 흰 심지. 둘레에 진짜 알파의 옅은 테 한 칸, 폼멜 뒤로 매끈하게 옅어지는 꼬리.
// 움직임은 은은하게: 칼날을 따라 미끄러지는 하이라이트 하나와 밝기 맥동만 둔다. 바깥 빛 번짐은 게임이 더한다.
import { fit, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL celes blade", desc: "A sword-shaped bolt of pure light pointing right: a crisp symmetric blade, crossguard, grip and pommel as one glowing silhouette, white core to gold rim, with a smooth fading tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [68, 26], density: 2, origin: [44, 12], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a5a1e", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 1 },
};

// 검 실루엣(정수 칸, y 는 중심선에서의 거리). 칸 x: -22 ~ 11
function inside(x, y) {
  const ay = Math.abs(y);
  if (x >= -8 && x <= 10) return ay <= (x <= 3 ? 2 : x <= 7 ? 1 : 0);      // 칼날과 뾰족한 칼끝
  if (x >= -11 && x <= -9) return ay <= (x === -10 ? 4 : 3);                 // 코등이 (끝이 둥글다)
  if (x >= -15 && x <= -12) return ay === 0;                                 // 손잡이 (가늘게)
  if (x >= -18 && x <= -16) return ay <= (x === -17 ? 2 : 1);                // 폼멜
  return false;
}

// 가장자리에서 몇 칸 안쪽인가 (1 = 가장자리)
function depth(x, y) {
  if (!inside(x, y)) return 0;
  for (let d = 1; d < 3; d++)
    for (const [dx, dy] of [[d, 0], [-d, 0], [0, d], [0, -d]]) if (!inside(x + dx, y + dy)) return d;
  return 3;
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  const pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);             // 0 → 1 → 0, 이음매 없음
  const hx = -8 + k * 22;                                           // 칼날을 따라 미끄러지는 하이라이트
  // 꼬리: 폼멜 뒤로 가운데 줄은 길게, 옆 줄은 짧게, 진짜 알파로 옅어진다
  for (let x = -19; x >= -22; x--) {
    const u = (-19 - x) / 4;
    p.blend(x + 0.5, 0.5, C[2], (1 - u) * (0.75 + 0.15 * pulse));
    if (u < 0.45) { p.blend(x + 0.5, -0.5, C[1], (0.45 - u) * 1.2); p.blend(x + 0.5, 1.5, C[1], (0.45 - u) * 1.2); }
  }
  for (let y = -6; y <= 6; y++)
    for (let x = -22; x <= 11; x++) {
      const d = depth(x, y);
      if (!d) {
        // 실루엣 바로 바깥 한 칸: 옅은 금빛 테 (칼날 쪽만, 진짜 알파)
        if (x >= -11 && x <= 10 && (inside(x + 1, y) || inside(x - 1, y) || inside(x, y + 1) || inside(x, y - 1)))
          p.blend(x + 0.5, y + 0.5, C[1], 0.28 + 0.1 * pulse);
        continue;
      }
      let c = d === 1 ? C[1] : d === 2 ? C[2] : WHITE;
      // 칼날 가운데 줄은 흰 심지, 손잡이·폼멜 가운데는 연금빛
      if (d >= 2 && y === 0 && x >= -8) c = WHITE;
      else if (x < -11) c = d >= 2 ? WHITE : x >= -15 ? C[2] : C[1];   // 손잡이는 연금빛 한 줄, 폼멜은 흰 심
      // 흐르는 하이라이트: 칼날 안쪽 줄을 한 칸씩 희게
      if (x >= -8 && Math.abs(y) === 1 && Math.abs(x - hx) < 1.5) c = d === 1 ? C[2] : C[3];
      p.px(x + 0.5, y + 0.5, c);
    }
  // 코등이 가운데 보석처럼 빛나는 점
  p.px(-9.5, 0.5, WHITE);
}
