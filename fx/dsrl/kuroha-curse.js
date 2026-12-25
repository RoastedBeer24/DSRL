// 쿠로하의 저주 표식이 다 차서 터질 때: 붉은 원 안에 여우 눈 모양 표식이 맺혔다가 안으로 조여들고,
// 한 번 하얗게 번쩍인 뒤 검은 조각과 붉은 불티가 사방으로 튀고, 먹빛 연기가 둥글게 번지며 사라진다. 0.6초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 진짜 알파로 칠하는 도형 (p.arc·p.ellipse·p.line 은 알파가 1 보다 작으면 망점이 된다)
const TE = (p, cx, cy, rx, ry, c, a) => p.each(cx - rx - 1, cy - ry - 1, cx + rx + 1, cy + ry + 1, (x, y, sx, sy) => {
  const dx = (x - cx) / rx, dy = (y - cy) / ry; if (dx * dx + dy * dy <= 1) p.blendPx(sx, sy, c, a);
});
const TA = (p, cx, cy, r, w, a0, a1, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy); if (d > r) return;
  let g = Math.atan2(dy, dx) - a0; g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2; if (g > a1 - a0) return;
  const u = g / (a1 - a0 || 1), ww = typeof w === "function" ? w(u) : w; if (ww <= 0 || d < r - ww) return;
  p.blendPx(sx, sy, c, typeof a === "function" ? a(u) : a);
});
const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL kuroha curse pop", desc: "A curse seal bursts: a crimson ring with a fox-eye glyph tightens inward, a white flash, black shards and red sparks fly out, a ring of dark smoke spreads and fades.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 68], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a050e", "#2a1430", "#a01a3a", "#ff3a5a", "#ffa0b8"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const pop = 0.2;                                     // 터지는 때 (비율)
  if (k < pop) {
    // 조여드는 고리와 여우 눈
    const u = k / pop, r = 13 - 7 * ease.inQuad(u), rot = u * 2.5;
    TA(p, 0, 0, r, 1.2, 0, Math.PI * 2, C[3], 0.95);
    TA(p, 0, 0, r + 2, 0.8, rot, rot + 4.2, C[4], 0.6 * u);
    for (let i = 0; i < 6; i++) {                       // 고리의 눈금
      const a = rot + i * Math.PI / 3, x = Math.cos(a) * (r + 3), y = Math.sin(a) * (r + 3);
      p.blend(x, y, C[4], 0.9);
    }
    // 여우 눈: 세로로 긴 동공
    TE(p, 0, 0, 4.5 * (1 - u * 0.3), 2.2, C[3], 0.95);
    TL(p, 0, -2, 0, 2, C[0], 1);
    p.blend(-1, -1, WHITE, 0.9 * u);
    return;
  }
  const s = (k - pop) / (1 - pop);
  // 터지는 순간: 흰 심지 두 칸 → 붉은 빛살 여덟 갈래
  if (s < 0.1) { p.disc(0, 0, 3.5 - 15 * s, WHITE, 1); p.disc(0, 0, 6, C[4], 0.55 * (1 - s / 0.1)); }
  if (s < 0.35) {
    const q = s / 0.35, L = 6 + 16 * ease.outCubic(q);
    for (let i = 0; i < 8; i++) {
      const a = i * Math.PI / 4 + 0.2, len = i % 2 ? L * 0.55 : L;
      TL(p, Math.cos(a) * 3, Math.sin(a) * 3, Math.cos(a) * len, Math.sin(a) * len, q < 0.3 ? WHITE : C[3], 0.95 * (1 - q));
    }
  }
  // 먹빛 연기 고리: 덩어리가 둘레로 번지며 엷어진다
  const rr = 5 + 14 * ease.outCubic(s), fade = 1 - ease.inQuad(s);
  const puffs = [];
  for (let i = 0; i < 22; i++) {
    const a = i * Math.PI / 11 + R.range(-0.25, 0.25), d = rr * R.range(0.75, 1.05), r0 = R.range(1.8, 3.4) * (0.6 + 0.6 * s);
    puffs.push([Math.cos(a) * d, Math.sin(a) * d - 3 * s, r0]);
  }
  for (const [x, y, r] of puffs) p.disc(x, y, r + 0.7, C[1], 0.5 * fade);
  for (const [x, y, r] of puffs) p.disc(x, y, r, C[0], 0.6 * fade);
  for (const [x, y, r] of puffs) p.disc(x - r * 0.3, y - r * 0.4, r * 0.4, C[2], 0.35 * fade);
  TA(p, 0, 0, rr + 1, 1, 0, Math.PI * 2, C[3], 0.6 * fade * (1 - s));
  // 검은 조각: 돌며 날아가 떨어진다, 한쪽 면이 붉게 빛난다
  for (let i = 0; i < 9; i++) {
    const a = R.range(0, 6.28), v = R.range(22, 34), life = R.range(0.5, 0.9);
    const q = clamp(s / life); if (q >= 1) continue;
    const d = 4 + v * ease.outCubic(q), x = Math.cos(a) * d, y = Math.sin(a) * d + 10 * q * q;
    const r = a + q * R.range(-12, 12), cx = Math.cos(r) * 1.8, cy = Math.sin(r) * 1.8;
    TL(p, x - cx, y - cy, x + cx, y + cy, C[0], 1);
    p.blend(x + cx, y + cy, Math.cos(r * 2) > 0.2 ? C[4] : C[3], 1 - q * 0.6);
    p.blend(x - cx, y - cy, C[2], 0.8 * (1 - q));
  }
  // 붉은 불티
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, 6.28), v = R.range(14, 26), life = R.range(0.35, 0.7);
    const q = clamp(s / life); if (q >= 1) continue;
    const d = 3 + v * ease.outQuart(q), x = Math.cos(a) * d, y = Math.sin(a) * d - 5 * q;
    p.blend(x, y, q < 0.25 ? WHITE : C[3], 1 - q);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.6 * (1 - q));
  }
}
