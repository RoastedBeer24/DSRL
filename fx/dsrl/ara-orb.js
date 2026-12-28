// 아라 불꽃 구슬: 금테를 두른 해태의 여의주. 속은 진홍, 소용돌이 무늬가 돌고, 뒤로 세 갈래 불갈기가 나부낀다. 오른쪽이 진행 방향. 2배 밀도.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL ara orb", desc: "A guardian beast's fire pearl flying right: a crisp gold rim around a crimson bead with a turning swirl and highlight, three curling mane-like flames streaming behind.",
  tags: ["dsrl", "fire", "loop"], size: [56, 32], origin: [38, 16], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#8a0a26", "#f0284a", "#ff8a5a", "#ffd86a", "#fff6d8"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  // 불갈기 세 갈래: 끝이 말려 올라간다
  for (const [s, L, w0] of [[-1, 24, 4.2], [1, 24, 4.2], [0, 33, 5]]) p.each(-37, -14, 0, 14, (x, y, sx, sy) => {
    const u = clamp(-x / L); if (x > 0 || u >= 1) return;
    const cy = s * (4.5 + 5 * u) + Math.sin(k * TAU - u * 5 + s) * 2.6 * u, w = w0 * (1 - u) ** 0.85, e = Math.abs(y - cy) / Math.max(w, 0.01);
    if (e < 1.15) p.blendPx(sx, sy, e < 0.4 && u < 0.7 ? C[3] : e < 0.8 ? C[2] : C[1], Math.min(1, (1.15 - e) * 4) * (1 - u * u));
  });
  p.each(-10, -10, 10, 10, (x, y, sx, sy) => {
    const r = Math.hypot(x, y); if (r > 9.4) return;
    const a = Math.min(1, (9.4 - r) * 1.6);
    if (r > 6.9) { p.blendPx(sx, sy, y < -2 ? C[4] : C[3], a); return; }                       // 금테
    if (r > 6) { p.blendPx(sx, sy, C[0], 1); return; }
    const s = Math.sin(Math.atan2(y, x) * 2 + r * 0.7 - k * TAU);
    p.blendPx(sx, sy, Math.hypot(x - 2, y + 2.6) < 1.5 ? WHITE : s > 0.4 ? C[2] : C[1], 1);
  });
}
