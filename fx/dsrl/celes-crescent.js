// 셀레스 초승달 검기: 진행 방향(오른쪽)에 수직으로 넓게 펼쳐진 초승달. 볼록한 쪽이 앞.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes crescent", desc: "A wide crescent of light flying convex side first, with a dithered afterimage behind.",
  tags: ["dsrl", "projectile", "loop"],
  size: [18, 42], origin: [11, 21], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  const R = 28, cx = -22, sp = 0.7;
  // 잔상 두 겹
  for (let k = 2; k >= 1; k--)
    p.arc(cx - k * 3, 0, R, (u) => 3.5 * Math.sin(Math.PI * u), -sp + 0.08 * k, sp - 0.08 * k,
      k === 2 ? C[0] : C[1], (u) => (k === 2 ? 0.3 : 0.5) * Math.sin(Math.PI * u) * (0.8 + 0.2 * Math.sin(ph + k)));
  // 본체
  p.arc(cx, 0, R, (u) => 0.8 + 5 * Math.sin(Math.PI * u) ** 0.8, -sp, sp,
    (u, v) => {
      const sh = Math.sin(u * 9 - ph);        // 날을 따라 흐르는 빛
      if (v > 0.62) return WHITE;
      if (v > 0.34) return sh > 0.6 ? WHITE : C[3];
      return v > 0.14 ? C[2] : C[1];
    }, (u, v) => (v < 0.14 ? 0.6 : 1));
  // 양 끝 반짝임
  const e = 0.5 + 0.5 * Math.sin(ph);
  if (e > 0.5) { p.px(cx + R * Math.cos(sp) + 1, -R * Math.sin(sp) - 1, C[3]); p.px(cx + R * Math.cos(sp) + 1, R * Math.sin(sp), C[3]); }
  p.glow(3, 0, 8, C[2], 0.45);
}
