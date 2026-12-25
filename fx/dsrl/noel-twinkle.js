// 노엘이 빗자루로 지나간 길에 남는 별(반복): 작은 오각별이 천천히 돌며 맥동하고, 네 갈래 반짝이가 번갈아 켜진다.
import { fit, WHITE, star } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const inPoly = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };

export const meta = {
  name: "DSRL noel twinkle", desc: "A small lingering star, looping: a five-pointed star slowly turning and pulsing, four-ray glints flicking on and off.",
  tags: ["dsrl", "arcane", "loop"],
  size: [40, 40], density: 2, origin: [20, 20], duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#8a6aff", "#ffc83a", "#fff0a0", "#7ae0ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, pul = 0.5 + 0.5 * Math.sin(k * Math.PI * 2);
  const rot = -Math.PI / 2 + k * (Math.PI * 2 / 5), r1 = 3.6 + 0.8 * pul;
  const outer = star(0, 0, r1 * 0.42, r1, 5, rot);
  p.each(-6, -6, 6, 6, (x, y, sx, sy) => { if (inPoly(outer, x, y)) { const d = Math.hypot(x, y); p.blendPx(sx, sy, d < 1 ? WHITE : d < 2 ? C[2] : C[1], 1); } });
  const g = Math.max(0, Math.sin(k * Math.PI * 4));
  const L = 2 + 4 * g;
  for (let d = r1; d < r1 + L; d += 0.5) { const a = (1 - (d - r1) / L) * g; p.blend(d, 0, C[3], a); p.blend(-d, 0, C[3], a); p.blend(0, d, C[3], a); p.blend(0, -d, C[3], a); }
}
