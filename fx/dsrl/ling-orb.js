// 링링 혼불: 비취색 작은 혼불. 아래는 둥글고 위로 꼬리가 흔들린다. 흰 심지 → 연비취 → 비취 → 짙은 청록 테.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL ling orb", desc: "A small jade spirit flame: round body, swaying pointed tail, white core.",
  tags: ["dsrl", "fire", "loop"],
  size: [12, 16], origin: [6, 10], duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0c3b3a", "#1a8c7a", "#4fe0b8", "#c8fff0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  const R = 3.6, TOP = -9;
  paint(p, -6, -10, 6, 6, (x, y) => {
    const up = Math.max(0, -y) / -TOP;
    const dx = x - Math.sin(ph - up * 2) * 1.2 * up * up;
    let w;
    if (y >= 0) w = Math.sqrt(Math.max(0, R * R - y * y));
    else w = y < TOP ? -1 : R * Math.pow(1 - up, 1.3);
    const e = w > 0.4 ? Math.abs(dx) / w : 2;
    if (e > 1.25) return;
    if (e > 1) return [C[1], (1.25 - e) * 2];
    const I = (1 - e) * (1 - 0.5 * up) + 0.06 * pulse;
    if (I > 0.6) return [WHITE, 1];
    if (I > 0.38) return [C[3], 1];
    if (I > 0.16) return [C[2], 1];
    return [C[1], 1];
  });
}
