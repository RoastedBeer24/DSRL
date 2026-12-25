// 여우불 집중 사격탄: 푸른 혼불 화살이 꼬리를 끌며 날아간다. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
// 둥근 머리(흰 심지 → 하늘색 → 푸른색 테)에서 위아래 대칭의 가는 꼬리가 뻗고, 꼬리는 진짜 알파로 매끈하게 옅어진다.
// 움직임: 꼬리를 따라 뒤로 흘러가는 밝은 마디 하나와 머리 밝기의 은은한 맥동.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL foxbolt", desc: "A small clean blue spirit-fire dart flying right: round white-cored head, a symmetric tapering tail fading smoothly, one bright knot flowing back.",
  tags: ["dsrl", "projectile", "loop"],
  size: [56, 24], origin: [40, 12], density: 2, duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  const knot = 2 + k * 9;                                   // 꼬리를 따라 뒤로 흐르는 밝은 마디
  paint(p, -20, -6, 8, 6, (x, y) => {
    const ay = Math.abs(y);                                 // 가운데 두 줄: 0.5
    const d = Math.hypot(x - 0.5, y);
    if (d < 3.2) return [d < 1.4 + 0.3 * pulse ? WHITE : d < 2.3 ? C[3] : C[2], 1];   // 머리
    if (x > 0.5) { if (d < 4.1) return [C[2], 0.35]; return; }                         // 머리 앞 옅은 테
    const q = (0.5 - x) / 19;                               // 꼬리 0(머리 쪽) → 1
    if (q > 1) return;
    const h = 2.9 * (1 - q) ** 1.3 + 0.35;
    if (ay > h + 0.6) return;
    const v = ay / (h + 0.6);                               // 0 가운데 → 1 테
    const kn = Math.abs(-x - knot) < 1.5 && ay < 1;         // 가운데 줄의 밝은 마디
    const c = kn ? WHITE : v < 0.35 ? (q < 0.45 ? C[3] : C[2]) : v < 0.75 ? (q < 0.6 ? C[2] : C[1]) : C[1];
    return [c, Math.min(1, (1 - q) * 1.7) * (v > 0.75 ? 0.5 : 1)];
  });
}
