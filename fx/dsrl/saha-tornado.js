// 사하 버스트 '모래 회오리': 아래는 좁고 위로 넓어지는 깔때기. 비스듬한 모래 띠가 옆으로 감아 돈다. 반복.
// 금빛 모래(밝은 띠) 사이는 진짜 알파로 비친다. 흰 부분은 가는 띠 가운데에만.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL saha tornado", desc: "A sand tornado funnel: narrow at the bottom, wide at the top, golden spiral bands wrapping around.",
  tags: ["dsrl", "wind", "loop"],
  size: [128, 176], origin: [64, 120], density: 2, duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#4a2a10", "#a8641c", "#e8a640", "#ffe6a8", "#ffffff"], seed: 2 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  paint(p, -32, -60, 32, 28, (x, y) => {
    const h = (26 - y) / 86;                                  // 0(아래) → 1(위)
    if (h < 0 || h > 1) return;
    const sway = Math.sin(h * 4 - k * Math.PI * 2) * 3 * h;
    const half = 3 + 27 * Math.pow(h, 0.85);
    const u = (x - sway) / half;                              // -1 ~ 1: 깔때기 안 가로 위치
    if (Math.abs(u) > 1) return;
    const depth = Math.sqrt(1 - u * u);                       // 원통의 앞면
    const ang = Math.asin(u);
    const band = Math.sin(ang * 2 + h * 44 - k * Math.PI * 2 * 2) * 0.8 + 0.2 * Math.sin(ang * 5 - h * 20 + k * Math.PI * 2 * 3);   // 감아 도는 띠 + 잔물결 (주기 맞춤)
    const edge = 1 - Math.abs(u);
    const fadeTop = h > 0.85 ? (1 - h) / 0.15 : 1;
    if (band > 0.82 && depth > 0.5) return [h < 0.5 ? WHITE : C[3], fadeTop];
    if (band > 0.45) return [C[2], (0.75 + 0.25 * depth) * fadeTop];
    if (band > 0.0) return [C[1], 0.55 * fadeTop];
    if (edge < 0.18) return [C[1], 0.35 * fadeTop];
    return [C[0], 0.22 * depth * fadeTop];
  });
}
