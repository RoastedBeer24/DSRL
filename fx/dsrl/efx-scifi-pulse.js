// 폐허 도시: 육각 충격파 (FA-00 이 고속 탄 고리를 풀 때, 순찰 안드로이드가 진압봉 벽을 내릴 때, 탐조등을 켤 때).
// 하얀 섬광 뒤 얇은 육각형 둘이 시차를 두고 번지며, 꼭짓점마다 빛점이 맺히고, 데이터 조각(짧은 점선)이 바깥으로 흩어진다.
// 0.45초. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 육각형 테 (꼭짓점이 위아래)
const hexring = (p, r, w, rot, c, a) => p.each(-r - w - 2, -r - w - 2, r + w + 2, r + w + 2, (x, y, sx, sy) => {
  const cr = Math.cos(rot), sr = Math.sin(rot), xx = x * cr + y * sr, yy = -x * sr + y * cr;
  const ax = Math.abs(xx), ay = Math.abs(yy), hd = Math.max(ax, ax * 0.5 + ay * 0.866);
  const e = Math.abs(hd - r * 0.866);
  if (e < w) p.blendPx(sx, sy, c, a * (1 - e / w));
});

export const meta = {
  name: "DSRL scifi pulse", desc: "A hexagonal shockwave: a white flash, two thin hexagons spreading one after the other with light beads on the corners, data fragments flicking outward.",
  tags: ["dsrl", "scifi", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06222a", "#107a8a", "#4ae8ff", "#b0f8ff", "#ffffff"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.06) {
    const f = 1 - t / 0.06;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.95);
    p.disc(0, 0, 6 + 2 * f, C[3], 0.35 * f);
  }
  for (let i = 0; i < 2; i++) {
    const s = Math.min(1, Math.max(0, (t - i * 0.07) / 0.36));
    if (s <= 0 || s >= 1) continue;
    const r = 4 + (i ? 20 : 27) * ease.outExpo(s), rot = (i ? 0.25 : 0) + 0.3 * s;
    hexring(p, r, s < 0.25 ? 1.4 : 1.0, rot, s < 0.2 ? WHITE : i ? C[2] : C[3], (i ? 0.55 : 0.85) * (1 - s));
    // 꼭짓점 빛점 (바깥 고리만)
    if (!i) for (let j = 0; j < 6; j++) {
      const a = rot + Math.PI / 2 + j * Math.PI / 3, vx = Math.cos(a) * r, vy = Math.sin(a) * r;
      p.blend(vx, vy, WHITE, 1 - s);
      p.blend(vx + Math.cos(a), vy + Math.sin(a), C[3], 0.6 * (1 - s));
    }
  }
  // 데이터 조각: 짧은 점선이 바깥으로
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), v = R.range(16, 26), st = R.range(0, 0.1), life = R.range(0.5, 0.8);
    const s = Math.min(1, Math.max(0, (k - st) / life));
    if (s <= 0 || s >= 1) continue;
    const d = 5 + v * ease.outCubic(s), ca = Math.cos(a), sa = Math.sin(a);
    for (let j = 0; j < 3; j++) if (j !== 1) p.blend(ca * (d - j * 1.5), sa * (d - j * 1.5), j ? C[2] : C[3], 1 - s);
  }
}
