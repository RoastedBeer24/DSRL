// 스칼렛: 포구 화염 (0.55초, 오른쪽으로 쏜다. 원점이 포구). 포문이 불을 뿜을 때·선장의 플린트록 사격.
// 첫 두 칸 흰 섬광 원뿔 → 진홍·주황 불덩이가 앞으로 밀려 나가며 식고 → 청록 유령 연기가 앞으로 번져 옅어진다. 불티 몇 줄기.
// 색: palette(불, 어두운 → 밝은), ghost(연기)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export const meta = {
  name: "DSRL scarlet muzzle", desc: "A cannon muzzle blast: a white cone flash, crimson fireballs pushed forward and cooling, teal ghost smoke billowing out and thinning, a few sparks.",
  tags: ["dsrl", "pirate", "muzzle", "one-shot"],
  size: [112, 72], density: 2, origin: [12, 36], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#3a0610", "#9a1828", "#ff4a50", "#ffa860", "#fff0c8"],
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"], seed: 3,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const F = fit(o.palette, 5), G = fit(o.ghost, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  // 섬광 원뿔
  if (t < 0.1) {
    const k = 1 - t / 0.1;
    p.each(0, -7, 18, 7, (x, y, sx, sy) => {
      const w = 1.5 + x * 0.38;
      if (Math.abs(y) > w || x > 18 * (0.6 + 0.4 * k)) return;
      const c = Math.abs(y) < w * 0.45 ? WHITE : F[4];
      p.blendPx(sx, sy, c, k);
    });
    p.disc(0, 0, 3.5 * k + 1, WHITE, 0.95);
  }
  // 연기 (뒤에): 앞으로 번지며 커지고 옅어진다
  for (let i = 0; i < 8; i++) {
    const R = rng(o.seed, i), st = R.range(0.02, 0.14), life = R.range(0.3, 0.42);
    const k = (t - st) / life;
    if (k <= 0 || k >= 1) continue;
    const dist = R.range(10, 34) * ease.outCubic(k), a = R.range(-0.5, 0.5);
    const x = Math.cos(a) * dist + 2, y = Math.sin(a) * dist - k * R.range(0, 4);
    const r = 1.5 + 3.2 * ease.outQuad(k);
    p.disc(x, y, r, G[1], 0.32 * (1 - k));
    p.disc(x - 0.5, y - 0.8, r * 0.6, G[2], 0.3 * (1 - k));
    if (k < 0.4) p.blend(x - 1, y - r * 0.6, G[3], 0.6 * (1 - k / 0.4));
  }
  // 불덩이: 앞으로 밀려 나가며 식는다
  for (let i = 0; i < 6; i++) {
    const R = rng(o.seed + 5, i), st = i * 0.012, life = R.range(0.16, 0.26);
    const k = (t - st) / life;
    if (k <= 0 || k >= 1) continue;
    const x = 3 + R.range(4, 15) * ease.outCubic(k) + i * 1.2, y = R.range(-3, 3) * ease.outQuad(k);
    const r = (3.0 + R.range(0, 2.0)) * (1 - k * 0.45);
    p.disc(x, y, r, k < 0.35 ? F[3] : k < 0.7 ? F[2] : F[1], 0.95 * (1 - k * k));
    if (k < 0.5) p.disc(x - 0.4, y - 0.3, r * 0.5, k < 0.2 ? WHITE : F[4], 0.9);
    p.light(x, y, F[3], 0.25 * (1 - k));
  }
  // 불티
  for (let i = 0; i < 7; i++) {
    const R = rng(o.seed + 9, i), life = R.range(0.18, 0.34), k = t / life;
    if (k >= 1) continue;
    const a = R.range(-0.45, 0.45), sp = R.range(40, 80), d = sp * life * ease.outQuad(k);
    const x = Math.cos(a) * d + 4, y = Math.sin(a) * d + k * k * 6;
    const tx = x - Math.cos(a) * 3 * (1 - k), ty = y - Math.sin(a) * 3 * (1 - k);
    lineB(p, tx, ty, x, y, (u) => (u > 0.6 ? WHITE : F[3]), (u) => u * (1 - k));
  }
}
