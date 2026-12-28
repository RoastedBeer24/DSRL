// 우로보로스 용왕의 숨결: 앞이 뾰족한 용 비늘 세 장이 줄지어 난다. 앞 비늘이 가장 크고, 뒤로 갈수록 작고 옅다. 오른쪽이 진행 방향. 반지름 10(화면) 기준. 2배 밀도.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL ouroboros scale breath", desc: "A dragon king's breath flying right: three overlapping spearhead scales of golden light, each with a dark spine and hot rim, shrinking and fading into two wisps behind.",
  tags: ["dsrl", "dragon", "projectile", "loop"], size: [104, 52], origin: [66, 26], density: 2, duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#6a3a08", "#e0941c", "#ffd45a", "#fff2c0", "#ffffff"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  for (const s of [-1, 1]) p.each(-64, -24, -6, 24, (x, y, sx, sy) => {                        // 양옆 김 두 가닥
    const u = clamp((-6 - x) / 56), cy = s * (15 - 9 * u) + Math.sin(k * TAU - u * 7) * 3 * u, w = 2.8 * (1 - u), e = Math.abs(y - cy);
    if (e < w) p.blendPx(sx, sy, C[2], Math.min(1, w - e) * (1 - u) * 0.8);
  });
  for (let i = 3; i >= 0; i--) {                                                                // i 0 은 맨 앞에 그대로 떠 있는 비늘, 나머지는 거기서 떨어져 나간다
    const u = i === 0 ? 0 : (i - 1 + k) / 3, z = 1 - 0.62 * u, X = 8 - 48 * u, a = 1 - u * u;         // 뒤로 밀려나며 작아진다
    fillPoly(p, [[24, 0], [12, 8], [2, 15], [-10, 19], [-5, 9], [-9, 0], [-5, -9], [-10, -19], [2, -15], [12, -8]].map(([x, y]) => [x * z + X, y * z]), (d, x, y) => {
      const v = Math.abs(y) / z;
      return [v < 1 && d > 3 * z ? C[1] : d < 1.4 ? C[3] : d < 3 ? C[2] : i === 0 && v < 6 ? WHITE : i < 2 && v < 9 ? C[3] : C[2], a];
    });
  }
}
