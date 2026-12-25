// 쿠로하의 그림자 순간이동: 발밑에 검은 그림자 웅덩이가 확 번지고, 웅덩이에서 검은 손가락 같은 그림자 가닥이
// 위로 솟아 휘어지며 몸을 감싸듯 오므라든 뒤 가라앉는다. 테에는 붉은 빛이 돌고 보랏빛 티끌이 떠오른다.
// 사라질 때와 나타날 때 같은 그림을 쓴다. 기준점은 몸 가운데. 0.45초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const TE = (p, cx, cy, rx, ry, c, a) => p.each(cx - rx - 1, cy - ry - 1, cx + rx + 1, cy + ry + 1, (x, y, sx, sy) => {
  const dx = (x - cx) / rx, dy = (y - cy) / ry; if (dx * dx + dy * dy <= 1) p.blendPx(sx, sy, c, a);
});

export const meta = {
  name: "DSRL kuroha shade", desc: "A shadow teleport: a black pool spreads under the body, shadow tendrils rise, curl inward around the body and sink back, a crimson rim and violet motes rising.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [96, 112], density: 2, origin: [48, 60], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#050308", "#1a0e22", "#4a2a6a", "#ff3a5a", "#d8b0ff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const fy = 14;                                              // 발밑
  const open = ease.outCubic(clamp(k / 0.25)), close = ease.inQuad(clamp((k - 0.55) / 0.42));
  const rx = 13 * open * (1 - close) + 0.5, ry = rx * 0.38;
  // 웅덩이: 붉은 테, 검은 속
  TE(p, 0, fy, rx + 1.2, ry + 0.8, C[3], 0.75);
  TE(p, 0, fy, rx, ry, C[0], 0.95);
  TE(p, -rx * 0.25, fy - ry * 0.3, rx * 0.5, ry * 0.4, C[1], 0.9);
  // 그림자 가닥: 웅덩이 둘레에서 솟아 몸 쪽으로 휘어 오므라든다
  const rise = Math.sin(Math.PI * clamp(k / 0.85));
  for (let i = 0; i < 7; i++) {
    const side = (i / 6) * 2 - 1, x0 = side * rx * 0.9, h = R.range(18, 30) * rise, curl = -side * R.range(5, 9) * clamp(k * 1.6);
    const ph = R.range(0, 6);
    for (let j = 0; j <= 14; j++) {
      const u = j / 14, x = x0 + curl * u * u + Math.sin(ph + u * 4 + k * 10) * 1.2, y = fy - h * u;
      const w = 1.8 * (1 - u) + 0.4;
      p.disc(x, y, w + 0.6, C[2], 0.5 * (1 - u * 0.5));
      p.disc(x, y, w, C[0], 0.95 - u * 0.3);
      if (j === 14) p.blend(x, y, C[3], 0.9 * rise);
    }
  }
  // 떠오르는 보랏빛 티끌
  for (let i = 0; i < 9; i++) {
    const x0 = R.range(-12, 12), st = R.range(0, 0.5), life = R.range(0.3, 0.5), s = (k - st) / life;
    if (s <= 0 || s >= 1) continue;
    p.blend(x0 + Math.sin(s * 6 + i) * 1.5, fy - 2 - 24 * ease.outCubic(s), s < 0.3 ? WHITE : C[4], 1 - s);
  }
}
