// 토비 얼음 결정: 대시한 자리에 솟는 길쭉한 얼음 결정. 탄을 막는다. 깎인 면마다 밝기가 다르고(왼쪽 위가 밝다),
// 흰 반짝임이 결정 위를 천천히 훑고 지나간다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL tobi crystal", desc: "A tall faceted ice crystal with a slow white glint sweeping up its faces and frost shards at its base.",
  tags: ["dsrl", "ice", "object", "loop"],
  size: [32, 44], origin: [16, 24], density: 2, duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a3a6a", "#3a7ac8", "#8fd0ff", "#d8f4ff", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const gy = 9 - k * 22;                                    // 반짝임 높이: 아래에서 위로
  paint(p, -8, -12, 8, 10, (x, y) => {
    // 큰 결정: 위아래로 뾰족한 육각 기둥 (폭 4.5, 높이 -11 ~ 7)
    const top = -11, bot = 7, W = 4.5;
    let w;
    if (y < top + 4) w = W * (y - top) / 4;
    else if (y > bot - 3) w = W * (bot - y) / 3;
    else w = W;
    const ax = Math.abs(x);
    if (y > top && y < bot && ax <= w) {
      if (Math.abs(y - (gy - x * 0.5)) < 1.0) return [WHITE, 1];   // 반짝임 띠
      if (ax > w - 0.9) return [C[1], 1];                           // 테
      if (x < -0.5) return [C[3], 1];                               // 밝은 면
      if (x < 1.5) return [C[2], 1];
      return [C[1], 1];
    }
    // 곁의 작은 결정 둘
    for (const [cx, cy, h] of [[-5.5, 6, 5], [5.5, 7, 4]]) {
      const dy = cy - y;
      if (dy >= 0 && dy <= h && Math.abs(x - cx) <= 1.6 * (1 - dy / h) + 0.4) return [dy > h * 0.6 ? C[3] : C[2], 1];
    }
  });
}
