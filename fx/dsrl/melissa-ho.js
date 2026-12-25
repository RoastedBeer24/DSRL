// 멜리사: "호!" 웃음 박자 (0.5초. 원점이 웃는 자리). "오~호호호" 의 한 박마다 하나씩 터진다.
// 하얀 섬광 뒤 금빛 육각 고리가 탁 벌어지고, 여덟 갈래 반짝임 빛살이 뻗었다 줄어들며, 금가루가 하트 모양 궤적처럼 위로 흩날려 오른다.
// 색: palette(꿀 금, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng, sparkle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa ho beat", desc: "One beat of a haughty 'oh-ho-ho' laugh: a white pop, a golden hexagon ring snapping open, an eight-ray sparkle that flares and shrinks, gold glitter rising and drifting.",
  tags: ["dsrl", "holy", "ui", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 48], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a3a08", "#c07a10", "#ffc23a", "#ffe890", "#ffffff"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  // 섬광
  if (t < 0.07) p.disc(0, 0, 5 * (1 - t / 0.07) + 2, WHITE, 0.9);
  // 육각 고리 (꼭짓점이 위)
  const rk = ease.outQuart(clamp(t / 0.28)), R = 5 + 11 * rk, fa = 1 - ease.inQuad(clamp((t - 0.15) / 0.33));
  const pts = [];
  for (let i = 0; i <= 6; i++) { const a = -Math.PI / 2 + i * Math.PI / 3; pts.push([Math.cos(a) * R, Math.sin(a) * R]); }
  for (let i = 0; i < 6; i++) p.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], rk < 0.35 ? WHITE : C[3], fa);
  for (let i = 0; i < 6; i++) { p.blend(pts[i][0], pts[i][1], WHITE, fa); p.light(pts[i][0], pts[i][1], C[2], 0.3 * fa); }
  // 반짝임 빛살
  const sk = t < 0.12 ? ease.outCubic(t / 0.12) : 1 - ease.inQuad(clamp((t - 0.12) / 0.25));
  if (sk > 0) sparkle(p, 0, 0, Math.round(3 + 7 * sk), C[3], WHITE, 0.6 * sk);
  // 금가루: 위로 떠오르며 흔들린다
  const Rn = rng(o.seed);
  for (let i = 0; i < 10; i++) {
    const a = -Math.PI / 2 + Rn.range(-1.3, 1.3), sp = Rn.range(14, 26), st = Rn.range(0, 0.08), ph = Rn.range(0, 6);
    if (t < st) continue;
    const q = clamp((t - st) / (D - st - 0.02));
    const d = sp * ease.outCubic(q);
    const x = Math.cos(a) * d + Math.sin(q * 7 + ph) * 1.5, y = Math.sin(a) * d - q * 6;
    p.blend(x, y, q < 0.3 ? WHITE : i % 2 ? C[3] : C[2], 1 - q);
    if (q < 0.5) p.light(x, y, C[2], 0.25 * (1 - q));
  }
  p.light(0, 0, C[2], 0.5 * (1 - k));
}
