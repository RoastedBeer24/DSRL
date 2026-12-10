// 셀레스 기본 사격: 검 모양으로 뭉친 빛의 투사체. 오른쪽이 진행 방향(칼끝).
// 칼날·코등이·손잡이의 실루엣을 한 덩어리의 빛으로 칠한다(재질 구분 없음):
// 흰 중심 → 연한 금빛 → 금빛 가장자리, 둘레에 옅은 빛 번짐, 손잡이 뒤로 흩어지는 빛 꼬리.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes blade", desc: "A sword-shaped bolt of pure light pointing right: blade, crossguard and grip as one glowing silhouette with a soft halo and a dissolving tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [34, 13], origin: [22, 6], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a5a1e", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 1 },
};

// 검 실루엣까지의 '안쪽 깊이'. 0 이하면 바깥. 칼날·코등이·손잡이를 하나의 모양으로 합친다.
function depth(x, y) {
  const ay = Math.abs(y);
  let d = -9;
  // 칼날: x -12 ~ 10, 끝으로 갈수록 가늘어지는 뾰족한 날
  if (x >= -12 && x <= 10.5) {
    const h = x < 3 ? 1.9 : 1.9 * (10.5 - x) / 7.5;
    d = Math.max(d, h - ay);
  }
  // 코등이: x -14 ~ -12, 위아래로 넓다
  if (x >= -14.5 && x <= -11.5) d = Math.max(d, Math.min(3.6 - ay, 1.5 - Math.abs(x + 13)));
  // 손잡이: x -19 ~ -14
  if (x >= -19.5 && x <= -14) d = Math.max(d, 1.1 - ay);
  // 폼멜: 손잡이 끝의 작은 구슬
  d = Math.max(d, 1.6 - Math.hypot(x + 20, y));
  return d;
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  // 손잡이 뒤로 흩어지는 빛 꼬리
  const tail = 7 + Math.sin(ph) * 1.5;
  for (let x = -22; x > -22 - tail; x--) {
    const a = 1 - (-22 - x) / tail;
    p.dot(x, 0, C[2], a * 0.75);
    if (a > 0.5) { p.dot(x, -1, C[1], (a - 0.5)); p.dot(x, 1, C[1], (a - 0.5)); }
  }
  p.shade(-22, -5, 12, 5, (x, y, out) => {
    const d = depth(x, y);
    // 둘레의 빛 번짐: 실루엣 바깥 한두 칸
    if (d <= 0) {
      if (d > -1.3) { out.a = 0.45 * (1 + d / 1.3); return C[1]; }
      return;
    }
    // 안쪽은 깊을수록 밝다. 일렁임: 칼날을 따라 흐르는 밝은 띠
    const wave = 0.35 * Math.sin(x * 0.7 - ph * 2);
    const k = d + wave;
    if (k > 1.15) return WHITE;
    if (k > 0.7) return C[3];
    if (k > 0.35) return C[2];
    return C[1];
  });
  // 칼끝과 코등이의 빛
  const pulse = 0.6 + 0.4 * Math.sin(ph * 2);
  p.glow(9, 0, 4, C[2], 0.5 * pulse);
  p.glow(-13, 0, 4, C[2], 0.3);
  p.glow(0, 0, 8, C[2], 0.18);
}
