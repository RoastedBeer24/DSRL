// 멜리사: 여왕의 위광 (1.0초. 원점이 여왕). 바닥 패턴에 들어설 때와 큰 웃음 "오~".
// 하얀 섬광 뒤 금빛 육각 칸 열둘이 고리로 터져 나가며 돌고(칸마다 꿀빛이 차 있다), 안쪽에 큰 육각 테가 벌어지며,
// 위로 왕관 모양 빛 가시 다섯이 솟았다 스러지고, 금가루가 반짝이며 내려앉는다.
// 색: palette(꿀 금, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng, sparkle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa royal crown", desc: "A queen's grand flourish: a white flash, a ring of twelve honey-filled hexagon cells bursting out and turning, a big hexagon frame opening, five crown spikes of light rising over the top, glitter settling down.",
  tags: ["dsrl", "holy", "aura", "one-shot"],
  size: [224, 200], density: 2, origin: [112, 104], duration: 1.0, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#6a3a08", "#c07a10", "#ffc23a", "#ffe890", "#ffffff"], seed: 9 },
};

const hexIn = (x, y, r) => {
  const ax = Math.abs(x), ay = Math.abs(y);
  return ay <= r && ax * 0.866 + ay * 0.5 <= r * 0.866 + 0.001 ? true : false;
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  if (t < 0.08) p.disc(0, 0, 12 * (1 - t / 0.08) + 4, WHITE, 0.9);
  // 큰 육각 테
  const fk = ease.outQuart(clamp(t / 0.35)), FR = 10 + 26 * fk, ffa = 1 - ease.inQuad(clamp((t - 0.3) / 0.6));
  for (let i = 0; i < 6; i++) {
    const a0 = -Math.PI / 2 + i * Math.PI / 3, a1 = a0 + Math.PI / 3;
    p.line(Math.cos(a0) * FR, Math.sin(a0) * FR, Math.cos(a1) * FR, Math.sin(a1) * FR, fk < 0.3 ? WHITE : C[3], ffa);
    p.line(Math.cos(a0) * (FR - 2), Math.sin(a0) * (FR - 2), Math.cos(a1) * (FR - 2), Math.sin(a1) * (FR - 2), C[1], ffa * 0.6);
  }
  // 육각 칸 고리: 터져 나가며 돈다
  const ck = ease.outCubic(clamp(t / 0.55)), cr = 14 + 30 * ck, rot = t * 1.6, cfa = 1 - ease.inQuad(clamp((t - 0.45) / 0.5));
  for (let i = 0; i < 12; i++) {
    const a = rot + i * Math.PI / 6, cx = Math.cos(a) * cr, cy = Math.sin(a) * cr * 0.9, r = 5.0 + (i % 2) * 0.8;
    p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
      const dx = x - cx, dy = y - cy;
      if (!hexIn(dx, dy, r)) return;
      const rim = !hexIn(dx, dy, r - 1);
      p.blendPx(sx, sy, rim ? (dy < 0 ? C[4] : C[3]) : dy < -r * 0.3 ? C[3] : dy > r * 0.4 ? C[1] : C[2], cfa);
    });
    p.light(cx, cy, C[2], 0.25 * cfa);
  }
  // 왕관 빛 가시 다섯
  const sk = clamp((t - 0.1) / 0.5);
  if (sk > 0 && sk < 1) {
    const h = Math.sin(sk * Math.PI);
    for (let i = 0; i < 5; i++) {
      const x = (i - 2) * 9, top = -26 - (i === 2 ? 14 : i % 2 ? 6 : 10) * h;
      p.beam(x, -20, x, top, 1.4 - Math.abs(i - 2) * 0.2, (u) => u > 0.7 ? WHITE : C[3], 0.9 * h);
      sparkle(p, x, top, 2 + Math.round(2 * h), C[3], WHITE, 0.4 * h);
    }
  }
  // 금가루: 위에서 반짝이며 내려앉는다
  const R = rng(o.seed);
  for (let i = 0; i < 22; i++) {
    const x0 = R.range(-48, 48), y0 = R.range(-46, 10), st = R.range(0.1, 0.5), sp = R.range(10, 24);
    const q = clamp((t - st) / 0.5);
    if (q <= 0 || q >= 1) continue;
    const x = x0 + Math.sin(q * 6 + i) * 2, y = y0 + sp * q;
    const tw = (Math.floor(t * 24) + i) % 3 === 0;
    p.blend(x, y, tw ? WHITE : C[3], Math.sin(q * Math.PI));
    if (tw) p.light(x, y, C[2], 0.3);
  }
  p.light(0, 0, C[2], 0.6 * (1 - k));
}
