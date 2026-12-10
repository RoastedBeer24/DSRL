// 링링 버스트 '혼 폭발': 비취빛 혼이 한꺼번에 터지는 큰 고리. 가운데 섬광 → 퍼지는 두 겹 고리 → 바깥으로 흩어지는 혼 꼬리.
// 흰 부분은 처음 몇 프레임의 가운데만 둔다 (눈부심 방지).
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL ling blast", desc: "A big jade soul explosion: brief center flash, two expanding rings, spirit wisps flying outward.",
  tags: ["dsrl", "explosion"],
  size: [112, 112], origin: [56, 56], duration: 0.7, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#0c3b3a", "#1a8c7a", "#4fe0b8", "#c8fff0", "#ffffff"], seed: 4 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, fade = 1 - k * k;
  const R1 = 8 + 46 * Math.sqrt(k), R2 = 4 + 34 * Math.sqrt(k);
  paint(p, -56, -56, 56, 56, (x, y) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    if (k < 0.25 && d < 10 * (1 - k * 4)) return [d < 5 * (1 - k * 4) ? WHITE : C[3], 1];
    const w1 = 3.2 * (1 - k) + 0.8;
    const e1 = Math.abs(d - R1);
    if (e1 < w1) return [e1 < w1 * 0.35 ? C[3] : C[2], fade];
    const e2 = Math.abs(d - R2);
    if (e2 < w1 * 0.8) return [C[1], 0.7 * fade];
    // 혼 꼬리 8 갈래: 고리 바깥으로 짧게
    const s = (a / (Math.PI * 2)) * 8, f = Math.abs(s - Math.round(s));
    if (f < 0.07 && d > R1 && d < R1 + 9 * (1 - k)) return [C[2], 0.8 * fade * (1 - (d - R1) / 9)];
    if (d < R2) return [C[0], 0.25 * fade];
  });
}
