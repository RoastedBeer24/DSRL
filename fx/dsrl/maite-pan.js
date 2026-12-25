// 마이트의 천칭 접시: 세 가닥 사슬에 매달린 얕은 금 그릇. 접시 윗면 가운데가 기준점. 2배 밀도.
import { fit, WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL maite balance pan", desc: "Shallow golden bowl with an engraved lapis band.",
  tags: ["dsrl", "prop"], size: [72, 44], origin: [36, 10], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#3a2408", "#7a5214", "#c8922a", "#ffd766", "#fff6c8", "#1d3f9a", "#5a9cf0"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 7), gold = (k) => k > 0.85 ? C[4] : k > 0.6 ? C[3] : k > 0.32 ? C[2] : C[1];
  p.each(-34, -8, 34, 32, (x0, y0, sx, sy) => {
    const x = x0 + 0.5, y = y0 + 0.5;
    const rim = Math.hypot(x / 31, y / 5);                                   // 입구 타원
    if (rim < 1) { p.blendPx(sx, sy, rim > 0.86 ? (y < 0 ? C[3] : C[4]) : y > 1 ? C[2] : C[1], 1); return; }
    if (y < 0) return;
    const b = Math.hypot(x / 31, y / 24);
    if (b < 1) { const k = 0.62 - x / 62 - y / 60; if (b > 0.93) { p.blendPx(sx, sy, C[0], 1); return; } const band = y > 9 - (x * x) / 260 && y < 14 - (x * x) / 200; p.blendPx(sx, sy, band ? (Math.floor((x + 100) / 5) % 2 ? C[5] : C[6]) : gold(k), 1); return; }
    if (y > 22 && y < 30) { const w = y < 25 ? 3.5 : 5 * (1 - (y - 25) / 6); if (Math.abs(x) < w) p.blendPx(sx, sy, gold(0.6 - x / 12), 1); }
  });
}
