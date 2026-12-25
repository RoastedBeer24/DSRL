// 부적 명중: 붉은 인(印)이 흰빛으로 번쩍 찍혔다 붉게 식고, 불붙은 종이 조각 여섯이 뒤집히며 흩어진다. 얇은 충격파 하나. 2배 밀도.
import { fit, ease, rand, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL talisman hit", desc: "A paper talisman bursts on contact: a brushed red seal stamps white then cools, a thin warm shock ring, six burning paper scraps tumble out.",
  tags: ["dsrl", "impact", "one-shot"], size: [72, 72], origin: [36, 36], density: 2, duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#c9b48a", "#f4ead0", "#ffffff", "#5a3a2a", "#d8243c", "#ffd9a0"], seed: 6 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn((x + 0.5) / 2, (y + 0.5) / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
// 인장 획: 둥근 네모 테 안에 十 자와 네 점 (화면 px)
const seal = (x, y, s) => {
  const ax = Math.abs(x), ay = Math.abs(y), m = Math.max(ax, ay), c = Math.hypot(Math.max(0, ax - s + 1.6), Math.max(0, ay - s + 1.6)) - 1.6 + Math.min(0, m - s + 1.6);
  if (Math.abs(c) < 0.55) return true;
  return (ax < 0.5 && ay < s - 1.6) || (ay < 0.5 && ax < s - 1.6) || (Math.abs(ax - s * 0.5) < 0.4 && Math.abs(ay - s * 0.5) < 0.4);
};
export function draw(p, t, o) {
  const C = fit(o.palette, 6), k = t / meta.duration;
  if (k >= 0.95) return;
  const s = 5 + 2.2 * Math.max(0, 1 - t / 0.06), sa = t < 0.16 ? 1 : Math.max(0, 1 - (t - 0.16) / 0.1), sc = t < 0.04 ? WHITE : t < 0.09 ? C[5] : C[4];
  const u = k / 0.85, rr = 4 + 12.5 * ease.outCubic(Math.min(1, u)), w = 4 * (1 - u) + 1;
  paint(p, -18, -18, 18, 18, (x, y) => {
    if (sa > 0 && seal(x, y, s)) return [sc, sa];
    const r = Math.hypot(x, y), e = rr - r;
    if (t < 0.035 && r < s + 1) return [WHITE, 0.85];
    if (u < 1 && e > -0.4 && e < w) return [u < 0.3 ? WHITE : C[5], (e < 0.5 ? 1 : (1 - (e - 0.5) / w) ** 2 * 0.45) * Math.min(1, 1.35 * (1 - u))];
  });
  for (let i = 0; i < 6; i++) {
    if (k < 0.08) break;
    const a = (i + 0.5 + (rand(i, 6) - 0.5) * 0.6) / 6 * TAU, d = (3 + 13 * ease.outCubic(k) * (0.75 + 0.25 * rand(i, 7))) * 2, cx = Math.cos(a) * d, cy = Math.sin(a) * d + 16 * k * k, th = a + k * (i % 2 ? 7 : -6), fl = Math.abs(Math.cos(k * 9 + i)) * 1.4 + 0.6, al = Math.min(1, (1 - k) * 2.2);
    p.each(cx - 4, cy - 4, cx + 4, cy + 4, (x, y, sx, sy) => {
      const lx = (x - cx) * Math.cos(th) + (y - cy) * Math.sin(th), ly = -(x - cx) * Math.sin(th) + (y - cy) * Math.cos(th);
      if (Math.abs(lx) < 2.6 && Math.abs(ly) < fl) p.blendPx(sx, sy, lx > 1.4 ? C[4] : lx > 0.5 ? C[5] : WHITE, al);
    });
  }
}
