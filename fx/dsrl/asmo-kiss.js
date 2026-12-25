// 아스모: 입맞춤 (0.6초). 원점이 하트 가운데. 하트가 톡 튀어나와 부풀었다가(흰 심지 → 분홍 → 자홍 테) 살짝 떠오르고,
// 작은 하트와 반짝임으로 흩어진다. 유혹의 눈짓·하트 낙인이 터질 때·귓속말이 나올 자리에 쓴다.
// 색: palette(자홍, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL asmo kiss", desc: "A pink heart pops out with a white core, swells, floats up a little and bursts into tiny hearts and sparkles.",
  tags: ["dsrl", "heart", "charm", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 44], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"], seed: 7 },
};

// 하트 안쪽이면 0..1 (1 이 가장 안쪽), 아니면 -1. s 는 반지름 비슷한 크기
const heart = (x, y, s) => {
  const X = x / s, Y = -y / s + 0.15;
  const v = (X * X + Y * Y - 1) ** 3 - X * X * Y * Y * Y;
  return v > 0 ? -1 : clamp(-v * 3);
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  const pop = k < 0.55, R = rng(o.seed);
  if (pop) {
    const s = 7.5 * ease.outBack(clamp(k / 0.25)) * (1 + 0.08 * Math.sin(k * 30)), dy = -4 * ease.outCubic(k / 0.55);
    if (s > 1) p.each(-11, -12 + dy, 11, 11 + dy, (x, y, sx, sy) => {
      const h = heart(x, y - dy, s);
      if (h < 0) return;
      p.blendPx(sx, sy, h > 0.9 ? WHITE : h > 0.55 ? C[3] : h > 0.12 ? C[2] : C[1], 1);
    });
    p.blend(-3, -4 + dy, WHITE, 0.95);
    p.light(0, dy, C[2], 0.5);
    if (k < 0.1) p.each(-12, -12, 12, 12, (x, y, sx, sy) => { const d = Math.hypot(x, y); if (d < 11) p.blendPx(sx, sy, WHITE, 0.6 * (1 - d / 11) * (1 - k / 0.1)); });
    return;
  }
  // 흩어짐: 작은 하트(3×3)와 반짝임
  const u = (k - 0.55) / 0.45, fade = 1 - ease.inQuad(u);
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + (i - 4) * 0.62 + R.range(-0.2, 0.2), d = 4 + R.range(9, 15) * ease.outCubic(u);
    const x = Math.cos(a) * d, y = Math.sin(a) * d - 4 - 3 * u;
    if (i % 3 === 0) {
      for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 0], [0, 0], [1, 0], [0, 1]]) p.blend(x + dx, y + dy, dy === 1 ? C[2] : C[3], fade);
      p.blend(x, y - 1, C[2], 0.6 * fade);
    } else {
      p.blend(x, y, WHITE, fade); p.blend(x + 1, y, C[3], 0.6 * fade); p.blend(x - 1, y, C[3], 0.6 * fade);
      p.blend(x, y + 1, C[3], 0.5 * fade); p.blend(x, y - 1, C[3], 0.5 * fade);
    }
    p.light(x, y, C[2], 0.25 * fade);
  }
}
