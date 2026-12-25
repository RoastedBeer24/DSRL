// 셀레스 초승달 검기: 진행 방향(오른쪽)에 수직으로 넓게 펼쳐진 초승달. 볼록한 쪽이 앞.
// 앞날은 흰 심지, 안쪽으로 연금빛 → 금빛, 안쪽 가장자리는 진짜 알파로 옅어진다. 양 끝은 뾰족하게 가늘어진다.
// 뒤에는 같은 모양의 잔상 한 겹(진짜 알파). 날을 따라 위에서 아래로 흐르는 하이라이트 하나와 밝기 맥동만 둔다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes crescent", desc: "A wide crescent of light flying convex side first: white leading edge, gold body fading inward, one clean afterimage.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 84], origin: [22, 42], density: 2, duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

const R = 28, CX = -22, SP = 0.72;
// 초승달 좌표: u 0(위 끝) → 1(아래 끝), v 0(안쪽) → 1(앞날). 밖이면 null
function lens(x, y, cx, wMax) {
  const dx = x - cx, d = Math.hypot(dx, y), ang = Math.atan2(y, dx);
  if (Math.abs(ang) > SP || d > R) return null;
  const u = (ang + SP) / (2 * SP), w = 0.6 + wMax * Math.sin(Math.PI * u) ** 0.9;
  if (d < R - w) return null;
  return { u, v: (d - (R - w)) / w };
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -11, -21, 7, 21, (x, y) => {
    const m = lens(x, y, CX, 5.6);
    if (m) {
      const { u, v } = m, end = Math.sin(Math.PI * u);    // 양 끝으로 갈수록 가늘고 어둡다
      const hl = Math.abs(u - k) < 0.08 ? 0.12 : 0;        // 날을 따라 흐르는 하이라이트
      const I = v + hl - (1 - end) * 0.25;
      if (I > 0.7) return [WHITE, 1];
      if (I > 0.45) return [C[3], 1];
      if (I > 0.22) return [C[2], 1];
      return [C[1], 0.45 + 0.25 * pulse];                  // 안쪽 가장자리: 진짜 알파로 옅게
    }
    const g = lens(x, y, CX - 3.5, 4.2);                   // 잔상
    if (g) return [C[1], (0.18 + 0.32 * g.v) * Math.sin(Math.PI * g.u) * (0.85 + 0.15 * pulse)];
  });
}
