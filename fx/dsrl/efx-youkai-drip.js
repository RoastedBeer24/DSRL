// 가라카사 소녀: 물결 표식이 맺힐 때 (1초, 게임이 sp 로 맞춘다). 위에서 빗방울 하나가 떨어져 수면에 닿고,
// 닿은 자리에서 잔물결 고리가 차례로 번진다. 끝으로 갈수록 가운데에 물빛이 고여 밝아지고, 끝 프레임에서 터질 준비.
// 둥근 탄처럼 보이지 않게 고리는 가늘고 옅게. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL youkai drip", desc: "A raindrop falls onto still water; thin ripples spread from where it landed one after another while light pools in the middle.",
  tags: ["dsrl", "water", "one-shot"],
  size: [88, 144], density: 2, origin: [44, 100], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06222a", "#107a8a", "#4ae8ff", "#b0f8ff", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const LAND = 0.22;
  // 떨어지는 빗방울: 속도에 따라 늘어난 물방울 줄기
  if (t < LAND) {
    const s = t / LAND, y = -46 + 46 * ease.inQuad(s), len = 3 + 6 * s;
    for (let j = 0; j <= len; j++) {
      const q = j / len;
      p.blend(0, y - j, q < 0.2 ? WHITE : q < 0.5 ? C[3] : C[2], 1 - q * 0.8);
    }
    p.blend(-1, y - 1, C[2], 0.7);
    p.blend(1, y - 1, C[2], 0.7);
    p.blend(-1, y - 2, C[2], 0.4);
    p.blend(1, y - 2, C[2], 0.4);
  }
  // 닿는 순간: 작은 물보라 (위로 튀었다 떨어지는 가는 줄기)
  if (t >= LAND) {
    const tt = t - LAND;
    for (let i = 0; i < 6; i++) {
      const a = -Math.PI / 2 + R.range(-1.1, 1.1), v = R.range(28, 44), life = R.range(0.2, 0.32);
      if (tt >= life) continue;
      const s = tt / life, x = Math.cos(a) * v * tt, y = Math.sin(a) * v * tt + 180 * tt * tt;
      p.blend(x, y, s < 0.4 ? WHITE : C[3], 1 - s);
      p.blend(x - Math.cos(a), y - Math.sin(a) + 1, C[2], 0.6 * (1 - s));
    }
    if (tt < 0.07) p.disc(0, 0, 2 + 2 * (1 - tt / 0.07), WHITE, 0.8);
  }
  // 잔물결: 닿은 뒤 셋이 차례로 번진다
  for (let i = 0; i < 3; i++) {
    const st = LAND + i * 0.2, life = 0.62;
    const s = (t - st) / life;
    if (s <= 0 || s >= 1) continue;
    const rr = 2 + 15 * ease.outCubic(s);
    sring(p, rr, 1.0, s < 0.2 ? C[4] : C[3], 0.75 * (1 - s));
    if (rr > 3) sring(p, rr - 2, 0.8, C[2], 0.35 * (1 - s));
  }
  // 가운데에 물빛이 고인다: 끝으로 갈수록 밝게, 마지막에 하얀 점
  const g = Math.max(0, (t - LAND) / (1 - LAND));
  if (g > 0) {
    p.disc(0, 0, 3 + 2 * g, C[2], 0.25 + 0.3 * g);
    p.disc(0, 0, 1 + 1.6 * g, C[3], 0.5 + 0.4 * g);
    if (k > 0.85) p.disc(0, 0, 2.2, WHITE, 0.9);
  }
}
