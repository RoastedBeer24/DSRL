// 아스트레아 별 글자(반복): 네 갈래로 뾰족한 금빛 별. 세로 빛살이 길고 숨 쉬듯 반짝인다. 둘레를 보랏빛 글자 획 셋이 돈다. 중심은 판정점.
import { fit, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL astrea star glyph", desc: "A crisp four-point gold star with long vertical rays and a white heart, twinkling, ringed by three small violet calligraphy strokes orbiting it.",
  tags: ["dsrl", "library", "star", "projectile", "loop"], size: [56, 56], density: 2, origin: [28, 28], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#4a3ab0", "#9a78f0", "#d8c8ff", "#ffc84a", "#fff2b8"] },
};
const star = (x, y, L, S) => Math.sqrt(Math.abs(y) / L) + Math.sqrt(Math.abs(x) / S);     // 안으로 휜 네 갈래 별 (1 이 가장자리)
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, tw = 0.5 + 0.5 * Math.sin(k * TAU);
  // 글자 획 셋: 붓으로 그은 짧은 호. 끝이 가늘다
  for (let i = 0; i < 3; i++) {
    const a0 = (k + i) * (TAU / 3);
    p.each(-22, -22, 22, 22, (x, y, sx, sy) => {
      let d = Math.atan2(y, x) - a0; d -= Math.round(d / TAU) * TAU;
      const u = (d + 0.42) / 0.84; if (u < 0 || u > 1) return;
      const w = 2.1 * Math.sin(u * Math.PI) ** 0.7 * (0.55 + 0.45 * u), e = Math.abs(Math.hypot(x, y) - 16 - 1.6 * (u - 0.5) * (i - 1));
      if (e < w) p.blendPx(sx, sy, e < w * 0.5 ? C[2] : C[1], Math.min(1, (w - e) * 2));
    });
  }
  const L = 21 + 5 * tw, S = 13 + 3 * tw;
  p.each(-20, -27, 20, 27, (x, y, sx, sy) => {
    const e = star(x, y, L, S), d = star((x + y) * 0.7071, (x - y) * 0.7071, 8, 8);
    const m = Math.min(e, d); if (m > 1.04) return;
    p.blendPx(sx, sy, e < 0.62 ? WHITE : e < 0.8 ? C[4] : C[3], Math.min(1, (1.04 - m) * 9));
  });
}
