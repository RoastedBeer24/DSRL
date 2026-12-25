// 노엘의 저주 물약: 적 위에 보랏빛 마녀 문양(고리 안의 오각별)이 그려지며 한 바퀴 돌고, 꼭짓점에서 고양이 발자국 모양 빛 점이
// 반짝인 뒤 안쪽으로 접혀 들어가며 사라진다. 이 문양이 붙은 적은 잠시 피해를 더 받는다. 0.7초.
import { fit, ease, clamp, WHITE, star } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };
const TA = (p, cx, cy, r, w, a0, a1, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy); if (d > r || d < r - w) return;
  let g = Math.atan2(dy, dx) - a0; g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2; if (g > a1 - a0) return; p.blendPx(sx, sy, c, a);
});

export const meta = {
  name: "DSRL noel hex", desc: "A violet witch sigil (a pentagram in a ring) draws itself and turns once, paw-print glints flash at its points, then it folds inward and vanishes.",
  tags: ["dsrl", "arcane", "curse", "one-shot"],
  size: [96, 96], density: 2, origin: [48, 48], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a4a", "#8a3aff", "#c88aff", "#f0d8ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const draw_ = ease.outCubic(clamp(k / 0.35)), fold = ease.inCubic(clamp((k - 0.65) / 0.32));
  const R = 12 * (1 - fold * 0.8), rot = -Math.PI / 2 + k * 1.6, a = 1 - fold;
  TA(p, 0, 0, R, 1.2, rot, rot + Math.PI * 2 * draw_, C[2], a);
  TA(p, 0, 0, R + 2, 0.8, rot, rot + Math.PI * 2 * draw_, C[1], 0.7 * a);
  const pts = star(0, 0, R * 0.38, R * 0.95, 5, rot);
  const tips = [0, 4, 8, 2, 6, 0].map((i) => pts[i]);
  const segs = 5 * clamp((k - 0.1) / 0.3);
  for (let j = 0; j < 5; j++) {
    const u = clamp(segs - j); if (u <= 0) continue;
    const [x0, y0] = tips[j], [x1, y1] = tips[j + 1];
    TL(p, x0, y0, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, j === Math.floor(segs) ? WHITE : C[3], a);
  }
  if (k > 0.4 && k < 0.7) for (let j = 0; j < 5; j++) {
    const [x, y] = tips[j], g = Math.sin(Math.PI * (k - 0.4) / 0.3);
    p.blend(x, y, WHITE, g); p.blend(x - 1, y - 1, C[3], g * 0.8); p.blend(x + 1, y - 1, C[3], g * 0.8); p.blend(x - 1.5, y + 0.5, C[2], g * 0.6); p.blend(x + 1.5, y + 0.5, C[2], g * 0.6);
  }
}
