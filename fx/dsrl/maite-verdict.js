// 마이트(스핑크스 판관): 판결의 순간 (0.75초). 흰 섬광 → 커다란 금빛 앙크가 솟았다 빛으로 흩어지고,
// 충격파 고리가 흰빛 → 금 → 청금석으로 퍼지며, 여덟 갈래 빛살이 짧게 뻗는다. 성역 원·수수께끼 답 칸의 판결 때
// 색: palette(금, 어두운 → 밝은), glyph(청금석)
import { fit, ease, clamp, Rng, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite verdict ankh", desc: "Judgement flash: a big golden ankh rises and scatters into light, a shock ring spreads white to gold to lapis, eight short rays shoot out.",
  tags: ["dsrl", "desert", "holy", "one-shot"],
  size: [160, 160], density: 2, origin: [80, 80], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#6a4a10", "#b8862a", "#ffd24a", "#fff0a8", "#ffffff"],
    glyph: ["#1a3a9a", "#4a7cff", "#8ad4ff", "#e0f4ff"], seed: 9,
  },
};

const ANKH = [
  "..###..",
  ".#...#.",
  "#.....#",
  "#.....#",
  ".#...#.",
  "..#.#..",
  "#######",
  "...#...",
  "...#...",
  "...#...",
  "...#...",
  "...#...",
];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.glyph, 4), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) p.disc(0, 0, 10 + 30 * t, WHITE, 0.7 * (1 - t / 0.07));
  // 충격파
  const s = clamp((t - 0.02) / 0.45);
  if (s > 0 && s < 1) {
    const r = 8 + 28 * ease.outCubic(s), w = 2.5 * (1 - s) + 0.6;
    p.ring(0, 0, r, w, s < 0.2 ? WHITE : s < 0.55 ? C[3] : G[2], 0.9 * (1 - s * 0.7));
    if (s < 0.6) p.ring(0, 0, r - w - 2, 0.8, C[2], 0.6 * (1 - s / 0.6));
  }
  // 빛살
  const rs = clamp(t / 0.3);
  if (rs < 1) for (let i = 0; i < 8; i++) {
    const a = i * TAU / 8 + Math.PI / 8, r0 = 6 + 10 * ease.outQuad(rs), r1 = r0 + 10 * (1 - rs);
    for (let d = r0; d < r1; d++) p.blend(Math.cos(a) * d, Math.sin(a) * d, d > r1 - 2 ? WHITE : C[3], 0.9 * (1 - rs));
  }
  // 앙크: 솟았다(0~0.15) 머물고(~0.4) 빛 조각으로 흩어진다
  const up = ease.outBack(clamp(t / 0.15)), dis = clamp((t - 0.35) / 0.35);
  if (dis < 1) {
    const sc = 2, oy = -4 - 4 * up;
    for (let j = 0; j < ANKH.length; j++) for (let i = 0; i < 7; i++) {
      if (ANKH[j][i] !== "#") continue;
      const h = ((i * 73856093) ^ (j * 19349663) ^ o.seed) >>> 0;
      if ((h % 1000) / 1000 < dis) {
        // 흩어진 조각은 위로 떠오르며 사라진다
        const f = dis - (h % 1000) / 1000;
        if (f < 0.4) p.blend((i - 3) * sc + Math.sin(h) * 4 * f, oy + (j - 6) * sc * up - 20 * f, C[3], 1 - f / 0.4);
        continue;
      }
      for (let v = 0; v < sc; v++) for (let u = 0; u < sc; u++) {
        const x = (i - 3) * sc + u, y = Math.round(oy + ((j - 6) * sc + v) * up);
        p.blend(x, y, t < 0.18 ? WHITE : (u + v) % 2 ? C[3] : C[4], 0.95);
      }
      p.blend((i - 3) * sc - 1, Math.round(oy + (j - 6) * sc * up), C[1], 0.6);
    }
  }
  // 위로 떠오르는 금 티끌
  for (let i = 0; i < 12; i++) {
    const x0 = R.range(-16, 16), d = R.range(0.05, 0.3), life = R.range(0.3, 0.45);
    const u = clamp((t - d) / life);
    if (u <= 0 || u >= 1) continue;
    p.blend(x0 + Math.sin(u * 6 + i) * 2, 6 - 30 * ease.outQuad(u), u < 0.4 ? C[4] : C[2], 1 - u);
  }
}
