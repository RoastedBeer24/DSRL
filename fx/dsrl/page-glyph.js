// 페이지 글자 덫: 공중에 써 놓은 빛나는 글자. 천천히 도는 마법진 테 안에 별빛 글자가 맥동한다.
// 테는 보랏빛 점선, 글자는 흰 심지의 금빛 획.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL page glyph", desc: "A floating written rune trap: a slowly turning dotted violet circle around a pulsing golden glyph.",
  tags: ["dsrl", "arcane", "loop"],
  size: [40, 40], origin: [20, 20], density: 2, duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#24164a", "#5a3a9a", "#a08aff", "#ffe9a0", "#ffd76a"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

// 글자 획 (선분들, 픽셀 가운데를 지나도록 .5): 세로 획 하나와 양쪽으로 갈라진 짧은 획, 가로 획 둘
const STROKES = [[0.5, -5.5, 0.5, 4.5], [0.5, -1.5, -3.5, -4.5], [0.5, -1.5, 4.5, -4.5], [-2.5, 4.5, 3.5, 4.5], [-1.5, 1.5, 2.5, 1.5]];
function segDist(x, y, s) {
  const [ax, ay, bx, by] = s, dx = bx - ax, dy = by - ay;
  const u = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
  return Math.hypot(x - ax - dx * u, y - ay - dy * u);
}

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, ph = k * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  paint(p, -10, -10, 10, 10, (x, y) => {
    const d = Math.hypot(x, y);
    // 도는 테: 점선
    if (d > 7.6 && d < 9.0) {
      const a = Math.atan2(y, x) + ph / 2;
      const on = Math.cos(a * 6) > -0.2;
      return on ? [C[2], 0.95] : [C[1], 0.6];
    }
    if (d > 7.6) return;
    let m = 9;
    for (const s of STROKES) m = Math.min(m, segDist(x, y, s));
    if (m < 0.5) return [pulse > 0.5 ? WHITE : C[3], 1];
    if (m < 0.8) return [C[4], 0.35];
    // 안쪽 옅은 빛 바탕
    return [C[1], 0.18 + 0.12 * pulse];
  });
}
