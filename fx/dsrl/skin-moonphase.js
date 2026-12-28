// 잔월의 마녀 노엘 — 달의 위상이 도는 마법진(반복). 원래 별 마법진(noel-circle)과 같은 크기.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL moon phase circle", desc: "A slowly turning magic circle: a double rim with tick marks, eight moons going through their phases around it and a large crescent in the middle. Seamless loop.",
  tags: ["dsrl", "magic", "loop"],
  size: [224, 224], density: 2, origin: [112, 112], duration: 2.0, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#141a4a", "#4a5ad0", "#9ad0ff", "#e8f4ff"] },
};
const TAU = Math.PI * 2;
export function draw(p, t, o) {
  p = hd(p); const C = fit(o.palette, 4), k = t / meta.duration, a0 = (k * TAU) / 8;
  const moon = (x, y, r, ph, c) => p.each(x - r - 1, y - r - 1, x + r + 1, y + r + 1, (xx, yy, sx, sy) => {
    const dx = xx - x, dy = yy - y, d = Math.hypot(dx, dy), a = clamp((r - d) * 2 + 0.5); if (a <= 0) return;
    const half = Math.sqrt(Math.max(0, r * r - dy * dy)), lit = ph < 0.5 ? dx > half * Math.cos(ph * TAU) : dx < -half * Math.cos(ph * TAU);   // 위상의 경계선
    p.blendPx(sx, sy, lit ? (d < r * 0.7 ? WHITE : c) : C[0], a * (lit ? 1 : 0.75));
  });
  p.each(-55, -55, 55, 55, (x, y, sx, sy) => {
    const d = Math.hypot(x, y); if (d > 54.6) return;
    const L = (r, w) => clamp((w - Math.abs(d - r)) * 2 + 0.3);
    let a = Math.max(L(53, 0.8), L(43, 0.5), L(26, 0.6)); const c = d > 50 || d < 30 ? C[2] : C[1];
    if (d > 48 && d < 52) { const q = ((Math.atan2(y, x) - a0) / TAU * 64 + 128) % 1; if (Math.abs(q - 0.5) < 0.12) a = Math.max(a, 0.8); }
    if (a > 0) p.blendPx(sx, sy, c, a);
    if (d < 43 && d > 26) p.blendPx(sx, sy, C[1], 0.10 + 0.05 * Math.sin(k * TAU + d * 0.3));
  });
  for (let i = 0; i < 8; i++) { const a = a0 + (i * TAU) / 8; p.line(Math.cos(a + 0.18) * 26, Math.sin(a + 0.18) * 26, Math.cos(a + 0.6) * 43, Math.sin(a + 0.6) * 43, C[1], 0.6); moon(Math.cos(a) * 34.5, Math.sin(a) * 34.5, 5.4, ((i + k) / 8) % 1, C[2]); }
  moon(0, 0, 15, 0.16 + 0.03 * Math.sin(k * TAU), C[2]);
  for (let i = 0; i < 5; i++) { const a = i * 2.4 - a0 * 2 * 8 / 8, r = 19 + (i % 2) * 3, w = Math.max(0, Math.sin((k * 2 + i / 5) * TAU)); p.blend(Math.cos(i * 2.4) * r, Math.sin(i * 2.4) * r, WHITE, w); }
}
