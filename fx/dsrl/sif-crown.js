// 시페르비아: 왕관 고리가 퍼질 때 (0.45초). 원점이 왕좌 자리. 왕관 모양 다섯 뿔의 금빛 테가 커지며 사라진다.
import { fit, ease, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL siferbia crown ring", desc: "A golden crown-shaped rim with five points grows out of the throne and fades.",
  tags: ["dsrl", "ring", "gold", "one-shot"], size: [144, 144], density: 2, origin: [72, 72], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#8a5a10", "#e8c060", "#fff0b0", "#6ab8ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 1) return;
  const a = 1 - ease.inQuad(k), R = 6 + 16 * ease.outCubic(k);
  const col = k < 0.3 ? WHITE : C[1];
  p.ring(0, 0, R, 1, col, a);
  // 왕관의 다섯 뿔: 고리 위로 솟은 삼각 테와 끝의 보석
  for (let i = 0; i < 5; i++) {
    const th = i / 5 * TAU - Math.PI / 2, h = R * 0.32 + 3, hw = 0.24;
    const bx0 = Math.cos(th - hw) * R, by0 = Math.sin(th - hw) * R, bx1 = Math.cos(th + hw) * R, by1 = Math.sin(th + hw) * R;
    const tx = Math.cos(th) * (R + h), ty = Math.sin(th) * (R + h);
    p.line(bx0, by0, tx, ty, col, a); p.line(bx1, by1, tx, ty, col, a);
    p.blend(tx, ty, WHITE, a); p.light(tx, ty, C[3], 0.7 * a);
    p.blend(Math.cos(th) * (R - 2), Math.sin(th) * (R - 2), C[3], a);
  }
  if (k < 0.3) p.glow(0, 0, 8, C[2], 0.6 * (1 - k / 0.3));
}
