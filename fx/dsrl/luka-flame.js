// 루카의 새끼 용이 뱉는 불꽃: 작은 용의 꼴. 뾰족한 주둥이와 뒤로 누운 뿔, 파닥이는 날개, 굽이치는 꼬리.
// 몸은 진홍 불, 심지는 청백색이라 주황 물방울 꼴의 적 탄과 헷갈리지 않는다. 오른쪽이 진행 방향. 2배 밀도.
import { fit, clamp, TAU } from "../../core/index.js";
import { fillPoly } from "./lib/sdf.js";
export const meta = {
  name: "DSRL luka flame", desc: "A tiny wyvern made of crimson fire with a blue-white heart: pointed snout, swept horns, flapping wings and a whipping tail, flying right.",
  tags: ["dsrl", "fire", "dragon", "loop"], size: [64, 40], origin: [40, 20], duration: 0.3, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#7a0c1c", "#e8263a", "#ff7a4a", "#a8ecff", "#ffffff"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, fl = Math.sin(k * TAU);
  // 꼬리: 뒤로 갈수록 가늘고 크게 굽이친다
  p.each(-40, -14, 2, 14, (x, y, sx, sy) => {
    const u = clamp(-x / 38), cy = Math.sin(k * TAU - u * 6.5) * 6 * u, w = 5.6 * (1 - u) ** 0.8;
    const e = Math.abs(y - cy) / Math.max(w, 0.01);
    if (e > 1.25 || u >= 1) return;
    const a = Math.min(1, (1.25 - e) * 4) * (1 - u) ** 0.6;
    p.blendPx(sx, sy, e < 0.34 && u < 0.6 ? C[3] : e < 0.75 ? C[2] : C[1], a);
  });
  // 날개 한 쌍: 위아래로 파닥인다
  for (const s of [-1, 1]) {
    const h = 13 + 3.5 * fl;
    fillPoly(p, [[3, s * 3], [-5, s * h], [-9, s * (h - 1)], [-8, s * (h - 5)], [-14, s * (h - 5.5)], [-11, s * 4.5], [-8, s * 2]], (d) => (d < 1.1 ? C[2] : [C[1], 0.9]));
  }
  // 머리: 주둥이와 뒤로 누운 뿔 둘
  fillPoly(p, [[16, 0], [10, 3], [6, 6.5], [-3, 10], [1, 5], [-6, 4.5], [-6, -4.5], [1, -5], [-3, -10], [6, -6.5], [10, -3]], (d, x) => (d > 3 ? C[4] : d > 1.9 ? C[3] : d > 0.9 ? C[2] : C[1]));
  p.each(4, -4, 8, 4, (x, y, sx, sy) => { if (Math.hypot((x - 6.2) / 1.5, (Math.abs(y) - 2.4)) < 0.9) p.blendPx(sx, sy, C[0], 0.95); });
}
