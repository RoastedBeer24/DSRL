// 별의 도서관: 마법진이 맺힌다. 바깥 고리를 빛이 한 바퀴 그리고, 고리 안쪽에 룬 눈금이 하나씩 새겨지며 천천히 돌고,
// 가운데 여덟 꼭지 별이 떠오른 뒤 0.8초 째에 하얗게 번쩍이며 터진다(그 자리에서 책이 탄을 쏜다). 1.0초.
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL library sigil", desc: "A magic circle forms: light traces the outer ring, rune ticks are etched one by one while it turns, an eight-point star rises in the middle, then it flashes white and bursts.",
  tags: ["dsrl", "library", "arcane", "one-shot"],
  size: [96, 96], density: 2, origin: [48, 48], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0a3a", "#4a2a9a", "#a98bff", "#e0d4ff", "#ffffff"], seed: 1 },
};

const POP = 0.8, R0 = 14;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const rot = t * 1.6, trace = ease.inOutQuad(clamp(t / 0.35)), pre = t < POP;
  const fade = pre ? 1 : 1 - clamp((t - POP) / 0.18);
  const grow = pre ? 1 : 1 + 0.5 * ease.outQuad(clamp((t - POP) / 0.18));
  const R = R0 * grow;
  // 바깥 고리 (그려진 몫만큼)
  p.each(-R - 2, -R - 2, R + 2, R + 2, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), an = (Math.atan2(y, x) + Math.PI * 2.5) % (Math.PI * 2) / (Math.PI * 2);
    if (an > trace) return;
    const e1 = Math.abs(d - R), e2 = Math.abs(d - (R - 3.5));
    if (e1 < 0.8) p.blendPx(sx, sy, !pre && t < POP + 0.06 ? WHITE : C[3], 0.95 * fade);
    else if (e2 < 0.6) p.blendPx(sx, sy, C[2], 0.7 * fade);
  });
  // 룬 눈금: 고리 사이에 하나씩 새겨진다 (모양이 셋 번갈아)
  const n = 8, shown = Math.floor(clamp((t - 0.15) / 0.5) * n + 0.001);
  for (let i = 0; i < Math.min(n, shown); i++) {
    const a = rot + (i / n) * Math.PI * 2, rr = R - 1.8, cx = Math.cos(a) * rr, cy = Math.sin(a) * rr;
    const tx = -Math.sin(a), ty = Math.cos(a), nx = Math.cos(a), ny = Math.sin(a);
    const seg = i % 3 === 0 ? [[-1, 0, 1, 0], [0, -1, 0, 1]] : i % 3 === 1 ? [[-1, -1, 1, 1], [1, -1, 1, 1]] : [[-1, 1, 0, -1], [0, -1, 1, 1]];
    for (const [u0, v0, u1, v1] of seg)
      for (let s = 0; s <= 1; s += 0.34) {
        const u = u0 + (u1 - u0) * s, v = v0 + (v1 - v0) * s;
        p.blend(cx + tx * u + nx * v, cy + ty * u + ny * v, C[4], 0.9 * fade);
      }
  }
  // 가운데 여덟 꼭지 별 (반대로 돈다)
  const sg = ease.outBack(clamp((t - 0.3) / 0.35));
  if (sg > 0) {
    for (let i = 0; i < 8; i++) {
      const a = -rot * 1.5 + i * Math.PI / 4, L = (i % 2 ? 4.5 : 7.5) * sg * grow;
      for (let j = 0; j <= L; j += 0.5) p.blend(Math.cos(a) * j, Math.sin(a) * j, j < L * 0.4 ? WHITE : C[3], (1 - j / (L + 1)) * fade);
    }
  }
  p.glow(0, 0, 10 + 6 * trace, C[2], (0.25 + 0.3 * clamp((t - 0.4) / 0.4)) * fade);
  // 터짐
  if (!pre && t < POP + 0.1) {
    const f = 1 - (t - POP) / 0.1;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95 * f);
    p.glow(0, 0, 22, C[3], 0.8 * f);
  }
}
