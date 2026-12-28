// FA-01 펄스탄: 가늘고 긴 에너지 바늘. 흰 심지가 앞뒤로 뾰족하고, 허리에 옅은 고리 하나가 뒤로 밀려나며 퍼진다. 오른쪽이 진행 방향.
import { fit, WHITE, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL fa01 pulse", desc: "A long slim energy needle flying right: a razor white core in an amber sheath with a thin pressure ring sliding back along it.",
  tags: ["dsrl", "projectile", "loop"], size: [60, 24], origin: [40, 12], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#a03810", "#ff8a24", "#ffd890", "#fff6e0", "#ffffff"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const X0 = -34, X1 = 14;
  p.each(X0, -6, X1, 6, (x, y, sx, sy) => {
    const f = x > 3 ? (X1 - x) / (X1 - 3) : clamp((x - X0) / (3 - X0)) ** 1.5, w = 4.2 * f, e = Math.abs(y) / Math.max(w, 0.01);
    if (e > 1.2) return;
    const a = Math.min(1, (1.2 - e) * 4) * (x < -8 ? clamp((x - X0) / 26) ** 0.8 : 1);
    p.blendPx(sx, sy, e < 0.42 ? WHITE : e < 0.72 ? C[2] : C[1], a);
  });
  // 뒤로 밀려나며 퍼지는 압력 고리 (비스듬히 본 타원)
  const rx = 3 - 16 * k, R = 5.5 + 3.5 * k;
  p.each(-20, -11, 8, 11, (x, y, sx, sy) => {
    const e = Math.abs(Math.hypot((x - rx) / 0.36, y) - R);
    if (e < 1.5) p.blendPx(sx, sy, C[2], (1 - e / 1.5) * (1 - k) * 0.9);
  });
}
