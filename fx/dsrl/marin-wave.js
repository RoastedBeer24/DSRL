// 마린 버스트 '해일': 가로로 이어 붙이는 파도 머리 조각(가로 주기 48). 위가 진행 방향.
// 맨 위는 흰 물보라 띠, 아래로 물빛 → 파랑 → 짙은 남색이 진짜 알파로 옅어진다. 마루가 오른쪽으로 흐른다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL marin wave", desc: "A tileable tsunami crest strip: white foam on top, cyan to deep blue body fading downward, crests flowing sideways.",
  tags: ["dsrl", "water", "loop"],
  size: [48, 40], origin: [24, 8], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0d2a5c", "#1b64b0", "#3fb6e0", "#b8f2ff", "#ffffff"], seed: 2 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  paint(p, -24, -8, 24, 32, (x, y) => {
    const ph = ((x + 24) / 48 - k) * Math.PI * 2;
    const top = -3 + 2.6 * Math.sin(ph) + 1.2 * Math.sin(ph * 2 + 1);   // 마루 높이 (주기 48 의 정수배 사인만)
    const d = y - top;
    if (d < 0) return;
    if (d < 1.5) return [WHITE, 1];
    if (d < 3.5) return [C[3], 1];
    if (d < 8) return [C[2], 0.95];
    if (d < 16) return [C[1], 0.85 - (d - 8) * 0.03];
    if (d < 34) return [C[0], 0.55 * (1 - (d - 16) / 18)];
  });
}
