// 균열의 베드르폴니르 '버릇': 봉해진 칸(반복 1.2초, 90×96. 칸 하나를 덮는다).
// 먹빛 바탕에 보라·흰 실이 마름모로 엮여 있고 그 위로 빛이 천천히 흐른다, 테두리 네 귀에 매듭, 가운데에 눈 하나가 좌우를 살피다 한 번 깜빡인다.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir sealed cell", desc: "A sealed floor cell: an ink-dark panel woven with slowly sliding violet and white diagonal threads, knots at the four corners, and a watching eye in the middle that glances side to side and blinks once.",
  tags: ["dsrl", "rift", "zone", "loop"],
  size: [180, 192], density: 2, origin: [90, 96], duration: 1.2, loop: true, fps: 15, bg: "dark",
  options: { palette: ["#1a0f3a", "#5a2ea8", "#b47aff", "#e8dcff", "#ffffff"] },
};
const INK = "#0a0518", S = 12;
const md = (v) => ((v % S) + S) % S;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  const off = 0;   // 실은 움직이지 않고 빛만 흐른다
  const blink = 1 - clamp(1 - Math.abs(k - 0.82) / 0.07);
  const W = 19, H = 8.5 * blink, lx = 4 * Math.sin(k * TAU), ir = Math.min(5.6, H * 0.86);
  p.each(-45, -48, 45, 48, (x, y, sx, sy) => {
    const ex = 44.5 - Math.abs(x), ey = 47.5 - Math.abs(y), e = Math.min(ex, ey);
    // 눈
    if (Math.abs(x) <= W + 1) {
      const lim = H * (1 - (x / W) ** 2), ay = Math.abs(y);
      if (Math.abs(x) <= W && ay <= lim + 0.9 && H > 0.5) {
        const d0 = lim - ay, d = Math.hypot(x - lx, y);
        if (d0 < 1.2) return p.blendPx(sx, sy, d0 < 0.45 ? C[3] : WHITE, 1);
        if (d < ir) {
          if (Math.hypot(x - lx + 1.6, y + 1.6) < 0.9) return p.blendPx(sx, sy, WHITE, 1);
          if (Math.abs(x - lx) < 1.2 * (1 - (y / (ir * 0.92)) ** 2) && ay < ir * 0.9) return p.blendPx(sx, sy, INK, 1);
          return p.blendPx(sx, sy, d > ir - 1.1 ? C[1] : d > ir * 0.55 ? C[2] : C[3], 1);
        }
        return p.blendPx(sx, sy, INK, 0.96);
      }
      if (Math.abs(x) <= W + 1 && ay < 1 && H <= 0.5) return p.blendPx(sx, sy, WHITE, 0.9);   // 감긴 눈의 금
    }
    // 테두리
    if (e < 1.5) return p.blendPx(sx, sy, e < 0.6 ? C[1] : C[2], 0.95);
    if (ex < 5 && ey < 5 && Math.abs(ex - 2.5) + Math.abs(ey - 2.5) < 2.6) return p.blendPx(sx, sy, WHITE, 0.95);   // 귀의 매듭
    p.blendPx(sx, sy, INK, 0.66);
    if (e < 4) p.blendPx(sx, sy, C[1], 0.3 * (1 - e / 4));
    // 엮인 실: 두 방향. 눈 둘레는 비운다
    const halo = Math.hypot(x / 1.35, y) < 17 ? 0.25 : 1;
    const a1 = md(x + y + off), a2 = md(x - y - off);
    const over = (Math.floor((x + y + off) / S) + Math.floor((x - y - off) / S)) & 1;   // 위아래로 번갈아 엮인다
    const sh = 0.7 + 0.3 * Math.sin(((x - y) / 93) * TAU + k * TAU);
    const on1 = a1 < 1, on2 = a2 < 1;
    if (on1 && (!on2 || over)) p.blendPx(sx, sy, sh > 0.9 ? C[3] : C[2], 0.75 * sh * halo);
    else if (on2) p.blendPx(sx, sy, C[3], 0.4 * halo * (1.5 - sh));
  });
}
