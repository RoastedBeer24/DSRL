// 노엘 버스트 B '유성 마법진'(반복): 하늘에 떠오른 커다란 마법진. 바깥 이중 고리에 룬 눈금이 돌고, 안에는 오각별과
// 작은 고리 다섯(별의 꼭짓점마다), 가운데 빛나는 별. 바깥과 안쪽이 반대로 돈다. 금빛·하늘빛 마녀의 색, 속은 비워 둔다.
import { fit, WHITE, star } from "../../core/index.js";

const TR = (p, cx, cy, r, w, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => { const d = Math.hypot(x - cx, y - cy); if (d <= r && d >= r - w) p.blendPx(sx, sy, c, typeof a === "function" ? a(Math.atan2(y - cy, x - cx)) : a); });
const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL noel meteor circle", desc: "A big magic circle in the sky, looping: a double outer ring with turning rune ticks, a pentagram with small rings at its points, a glowing star in the middle; layers turn opposite ways.",
  tags: ["dsrl", "arcane", "loop"],
  size: [112, 112], origin: [56, 56], duration: 2.0, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a1a6a", "#6a5aff", "#7ae0ff", "#ffd23a", "#fff4c0"] },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, a1 = k * Math.PI * 2 / 5, a2 = -k * Math.PI * 2 / 3;
  const R = 50;
  TR(p, 0, 0, R, 1.5, C[2], (g) => 0.75 + 0.25 * Math.sin(g * 3 - k * Math.PI * 6));
  TR(p, 0, 0, R - 4, 1, C[1], 0.9);
  // 룬 눈금: 고리 사이를 돈다
  for (let i = 0; i < 30; i++) {
    const g = a1 + i * Math.PI * 2 / 30, long = i % 5 === 0;
    TL(p, Math.cos(g) * (R - 3.5), Math.sin(g) * (R - 3.5), Math.cos(g) * (R - (long ? 0.5 : 2)), Math.sin(g) * (R - (long ? 0.5 : 2)), long ? C[3] : C[2], 0.9);
  }
  TR(p, 0, 0, R - 9, 1, C[3], 0.7);
  // 오각별
  const pts = star(0, 0, 14, R - 10, 5, -Math.PI / 2 + a2);
  const tips = [0, 4, 8, 2, 6, 0].map((i) => pts[i]);
  for (let j = 0; j < 5; j++) TL(p, tips[j][0], tips[j][1], tips[j + 1][0], tips[j + 1][1], C[3], 0.95);
  for (let j = 0; j < 5; j++) {
    const [x, y] = pts[j * 2];
    TR(p, x, y, 4, 1, C[2], 0.9);
    p.blend(x, y, (Math.floor(k * 10) + j) % 5 === 0 ? WHITE : C[4], 1);
  }
  TR(p, 0, 0, 13, 1, C[2], 0.8);
  // 가운데 별
  const pul = 0.5 + 0.5 * Math.sin(k * Math.PI * 4);
  const cs = star(0, 0, 2.5, 6 + pul, 5, -Math.PI / 2 - a2);
  for (let j = 0; j < 5; j++) TL(p, 0, 0, cs[j * 2][0], cs[j * 2][1], C[4], 1);
  p.disc(0, 0, 2.2, WHITE, 1);
}
