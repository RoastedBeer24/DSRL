// 셀레스 버스트 '빛의 일섬': 화면 폭에 가까운 큰 초승달 검기. 볼록한 쪽(위)이 앞이고 위로 날아간다.
// 앞날은 가는 흰 심지, 안쪽으로 연금빛 → 금빛 → 남색 끝자락이 진짜 알파로 옅어진다. 양 끝은 뾰족하게 가늘어진다.
// 뒤(아래)에 같은 모양의 잔상 두 겹. 날을 따라 가운데에서 양 끝으로 흐르는 하이라이트와 약한 밝기 맥동.
// 넓은 면이 오래 화면을 덮으므로 흰 부분은 앞날의 얇은 띠로만 둔다 (눈부심 방지).
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes burst crescent", desc: "A huge crescent sword wave of light flying upward: thin white leading edge, gold body fading inward, two afterimages.",
  tags: ["dsrl", "projectile", "loop"],
  size: [236, 88], origin: [118, 22], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

const R = 150, SP = 0.84, APEX = -18;
// 초승달 좌표: u 0(왼 끝) → 1(오른 끝), v 0(안쪽) → 1(앞날). 밖이면 null. dy 는 잔상용 아래 이동
function lens(x, y, dy, wMax) {
  const cy = APEX + R + dy, dx = x, ddy = y - cy;
  const d = Math.hypot(dx, ddy), ang = Math.atan2(dx, -ddy);   // 0 = 바로 위
  if (Math.abs(ang) > SP || d > R) return null;
  const u = (ang + SP) / (2 * SP), w = 0.8 + wMax * Math.sin(Math.PI * u) ** 0.8;
  if (d < R - w) return null;
  return { u, v: (d - (R - w)) / w };
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -118, -22, 118, 66, (x, y) => {
    const m = lens(x, y, 0, 24);
    if (m) {
      const { u, v } = m, end = Math.sin(Math.PI * u);
      // 가운데서 양 끝으로 부드럽게 흐르는 하이라이트(가우스 모양이라 끊기지 않는다)
      const hl = 0.09 * Math.exp(-(((Math.abs(u - 0.5) - k * 0.5) / 0.06) ** 2));
      const I = v + hl - (1 - end) * 0.3;
      if (I > 0.86) return [WHITE, 1];
      if (I > 0.66) return [C[3], 1];
      if (I > 0.4) return [C[2], 0.95];
      if (I > 0.18) return [C[1], 0.75 + 0.15 * pulse];
      return [C[0], 0.35 + 0.15 * pulse];                 // 안쪽 끝자락: 남색으로 옅게
    }
    const g1 = lens(x, y, 10, 16);
    if (g1) return [C[1], (0.14 + 0.3 * g1.v) * Math.sin(Math.PI * g1.u) * (0.85 + 0.15 * pulse)];
    const g2 = lens(x, y, 20, 10);
    if (g2) return [C[0], (0.1 + 0.25 * g2.v) * Math.sin(Math.PI * g2.u)];
  });
}
