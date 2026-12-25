// 네페르 강화 '황금 스카라베'의 탄(반복): 오른쪽을 보는 작은 금빛 스카라베. 둥근 등딱지(금, 가운데 줄)와 머리,
// 앞다리로 작은 태양 알을 밀고, 청록 날개가 빠르게 파닥인다. 0.2초. 게임이 진행 방향으로 돌려 그린다.
import { fit, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer scarab", desc: "A small golden scarab facing right: round gold shell with a center seam, head, front legs pushing a tiny sun ball, turquoise wings flutter fast.",
  tags: ["dsrl", "projectile", "loop", "sun", "insect"],
  size: [40, 36], density: 2, origin: [18, 18], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a4008", "#d89018", "#ffd24a", "#fff0a0", "#5ae8d8"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, flap = Math.abs(Math.sin(k * TAU));
  // 날개 (반투명 청록, 위아래로 파닥)
  for (const s of [-1, 1]) {
    const wy = s * (3 + 3 * flap);
    p.each(-7, -8, 1, 8, (x, y, px, py) => {
      const q = Math.hypot((x + 0.5 + 3) / 4.5, (y + 0.5 - wy) / (1.4 + 1.2 * flap));
      if (q < 1 && Math.sign(y + 0.5 || s) === s) p.blendPx(px, py, q < 0.5 ? C[3] : C[4], 0.55 * (1 - q * 0.5));
    });
  }
  // 등딱지
  p.each(-6, -4, 3, 4, (x, y, px, py) => {
    const q = Math.hypot((x + 0.5 + 1.5) / 4.6, (y + 0.5) / 3.6);
    if (q > 1) return;
    p.blendPx(px, py, q > 0.82 ? C[0] : (x + 1.5 < -1 && y < 0) ? C[3] : q < 0.5 ? C[2] : C[1], 1);
  });
  for (let x = -5; x <= 1; x++) p.blend(x, 0, C[0], 0.7);   // 가운데 줄
  // 머리
  p.disc(4, 0, 1.6, C[1], 1); p.blend(4, -1, C[3], 1);
  // 다리
  for (const [x, y] of [[-3, -4], [-3, 4], [0, -4], [0, 4], [5, -2], [5, 2]]) p.blend(x, y, C[0], 0.9);
  // 미는 태양 알
  p.disc(8, 0, 1.8, C[2], 1); p.blend(8, 0, WHITE, 1);
}
