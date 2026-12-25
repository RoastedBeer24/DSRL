// 무명객 보조 '칼바람'(반복): 날갯짓이 던진 바람 칼날. 진행 방향(오른쪽)에 수직으로 펼쳐진 얇은 초승달이고 볼록한 쪽이 앞이다.
// 앞날은 흰 심지, 안쪽으로 옥빛이 진짜 알파로 옅어진다. 양 끝은 뒤로 휘며 실처럼 가늘어지고, 뒤로 바람결 잔상 두 겹이 따른다.
// 날을 따라 흐르는 하이라이트 하나.
import { fit, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mumyeong wind blade", desc: "A thin crescent of cutting wind flying convex side first: white leading edge, jade body fading inward, wispy tips swept back, two faint afterimages.",
  tags: ["dsrl", "wind", "projectile", "loop"],
  size: [52, 80], density: 2, origin: [36, 40], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 2 },
};

const R = 24, CX = -19, SP = 0.8;
// 초승달 좌표: u 0(위 끝) → 1(아래 끝), v 0(안쪽) → 1(앞날). 밖이면 null
function lens(x, y, cx, wMax) {
  const dx = x - cx, d = Math.hypot(dx, y), ang = Math.atan2(y, dx);
  if (Math.abs(ang) > SP || d > R) return null;
  const u = (ang + SP) / (2 * SP), w = 0.5 + wMax * Math.sin(Math.PI * u) ** 1.1;
  if (d < R - w) return null;
  return { u, v: (d - (R - w)) / w };
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * TAU);
  p.each(-17, -20, 8, 20, (x, y, sx, sy) => {
    const m = lens(x, y, CX, 4.4);
    if (m) {
      const { u, v } = m, end = Math.sin(Math.PI * u);
      const hl = Math.abs(u - k) < 0.09 ? 0.14 : 0;
      const I = v + hl - (1 - end) * 0.3;
      if (I > 0.72) return p.blendPx(sx, sy, WHITE, 1);
      if (I > 0.48) return p.blendPx(sx, sy, C[4], 0.95);
      if (I > 0.24) return p.blendPx(sx, sy, C[3], 0.8);
      return p.blendPx(sx, sy, C[2], 0.4 + 0.2 * pulse);
    }
    const g1 = lens(x, y, CX - 3.5, 3.4);                    // 잔상 1
    if (g1) return p.blendPx(sx, sy, C[2], (0.16 + 0.3 * g1.v) * Math.sin(Math.PI * g1.u) * (0.8 + 0.2 * pulse));
    const g2 = lens(x, y, CX - 7, 2.4);                      // 잔상 2
    if (g2) return p.blendPx(sx, sy, C[1], (0.1 + 0.2 * g2.v) * Math.sin(Math.PI * g2.u));
  });
}
