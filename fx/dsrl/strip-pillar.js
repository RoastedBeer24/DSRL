// 모래 기둥 (보스 카드 '네페르'): 금테를 두른 사암 오벨리스크. 끝이 아래로 내리꽂힌다.
import { fit, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-pillar", desc: "A sandstone obelisk falling point down: lit left face, shaded right, gold bands and carved marks.",
  tags: ["dsrl", "strip"], size: [36, 108], origin: [18, 54], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#5a3a1c", "#a87a40", "#d8b070", "#f6dca0", "#ffcc48", "#fff4c8"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 6);
  p.each(-18, -54, 18, 54, (x, y, sx, sy) => {
    const half = y < 34 ? 13 + (34 - y) * -0.03 + 2 : (54 - y) * 0.75; if (Math.abs(x) > half || y < -52) return;
    const e = half - Math.abs(x), left = x < -2; let c = left ? C[3] : x < 5 ? C[2] : C[1];
    if (e < 1.6) c = left ? C[5] : C[0];
    const band = (y > -46 && y < -41) || (y > 27 && y < 32); if (band) c = left ? C[5] : C[4];
    const gy = ((y + 38) % 13 + 13) % 13, gi = Math.floor((y + 38) / 13);
    if (!band && y > -38 && y < 24 && Math.abs(x) < 6.5) { const m = gi % 3 === 0 ? Math.abs(Math.hypot(x, gy - 6) - 3.4) < 0.9 : gi % 3 === 1 ? Math.abs(gy - 6 - Math.sin(x * 0.9) * 1.7) < 1 : Math.abs(Math.abs(x) + Math.abs(gy - 6) - 4) < 0.95; if (m) c = C[0]; }
    p.blendPx(sx, sy, c, clamp(e * 1.5 + 0.3));
  });
}
