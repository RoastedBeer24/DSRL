// 리베타: 폭탄 폭발 (0.8초). 하얀 섬광 → 금빛 심지의 불덩이가 부풀며 주황·빨강으로 식고, 둘레로 흰 충격 고리가 번지며,
// 놋쇠 불티가 사방으로 튀어 떨어지고, 불덩이가 갈색 연기로 바뀌어 위로 피어오르며 옅어진다. 폭발 범위 반지름 22 가 불덩이 크기
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rivetta bomb blast", desc: "A bomb blast: a white flash, a fireball with a golden heart cooling to orange and red, a white shock ring, brass sparks flung out and falling, and brown smoke billowing up.",
  tags: ["dsrl", "explosion", "steampunk", "one-shot"],
  size: [168, 168], density: 2, origin: [84, 92], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0a08", "#b0201a", "#ff7a2a", "#ffd86a", "#ffffff"], smoke: ["#1e1612", "#4a3a30", "#7a6656", "#b8a690", "#e8dcc8"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), S = fit(o.smoke, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 섬광
  if (t < 0.07) { const f = 1 - t / 0.07; p.disc(0, 0, 12 + 10 * (1 - f), WHITE, 0.95 * f); }
  // 충격 고리
  const rs = clamp(t / 0.3);
  if (rs < 1) {
    const rr = 8 + 26 * ease.outCubic(rs);
    for (let a = 0; a < Math.PI * 2; a += 0.03) {
      p.blend(Math.round(Math.cos(a) * rr), Math.round(Math.sin(a) * rr * 0.92), rs < 0.3 ? WHITE : C[3], 0.85 * (1 - rs));
      p.blend(Math.round(Math.cos(a) * (rr - 1.5)), Math.round(Math.sin(a) * (rr - 1.5) * 0.92), C[2], 0.4 * (1 - rs));
    }
  }
  // 불덩이: 덩이 아홉이 부풀고 식는다
  for (let i = 0; i < 9; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(0, 12), r0 = R.range(5, 9), st = R.range(0, 0.06), life = R.range(0.32, 0.5);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d - 6 * s;
    const r = r0 + 6 * ease.outQuart(s);
    const hot = s < 0.15 ? 4 : s < 0.35 ? 3 : s < 0.6 ? 2 : 1;
    p.disc(x, y, r, (q, g) => (q < 0.4 ? C[Math.min(4, hot)] : Math.sin(g) < -0.2 ? C[Math.min(4, hot)] : C[Math.max(1, hot - 1)]), (q) => 0.95 * (1 - ease.inQuad(s)) * (1 - q * q * q));
  }
  // 연기: 불덩이가 식은 자리에서 여러 덩이로 피어오른다
  for (let i = 0; i < 11; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(3, 15), st = R.range(0.16, 0.34), r0 = R.range(2.5, 5);
    const s = clamp((t - st) / (meta.duration - st));
    if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a) * v * ease.outCubic(s), y = Math.sin(a) * v * 0.7 * ease.outCubic(s) - R.range(8, 18) * s;
    const r = r0 + R.range(4, 7) * ease.outQuart(s);
    p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.3 && q > 0.45 ? S[3] : q < 0.5 ? S[2] : S[1]), (q) => 0.42 * (1 - ease.inQuad(s)) * (1 - q * q));
  }
  // 놋쇠 불티
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(28, 46), st = R.range(0, 0.05), life = R.range(0.35, 0.6);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 6 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 16 * s * s;
    const tx = Math.cos(a) * (d - 3), ty = Math.sin(a) * (d - 3) + 16 * s * s * 0.8;
    p.line(Math.round(tx), Math.round(ty), Math.round(x), Math.round(y), s < 0.3 ? WHITE : C[3], 0.9 * (1 - s));
    p.blend(Math.round(x), Math.round(y), WHITE, 1 - s);
  }
}
