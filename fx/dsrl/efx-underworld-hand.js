// 저승 등불 거리: 망자의 손 (시오리 3구역 겹, 손이 솟을 줄의 예고와 함께 화면 아래 가장자리에 깐다).
// 아래(원점)에서 창백한 손이 물결처럼 솟아올라 손가락 다섯이 위로 뻗고, 끝에 혼불 같은 빛이 맺힌 뒤
// 0.95초쯤(혼이 솟는 순간) 손이 쥐듯 오므라들며 흩어진다. 1.2초. 가운데 하양 → 연파랑 → 파랑, 둘레는 옅게.
import { fit, ease, WHITE, Rng, clamp, noise2 } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 굵은 선: (x0,y0)→(x1,y1), 굵기 w0→w1, 밝기는 선 가운데가 진하다
const stroke = (p, x0, y0, x1, y1, w0, w1, C, a) => {
  const L = Math.hypot(x1 - x0, y1 - y0) || 1, n = Math.ceil(L * 2);
  const minx = Math.min(x0, x1) - w0 - 2, maxx = Math.max(x0, x1) + w0 + 2, miny = Math.min(y0, y1) - w0 - 2, maxy = Math.max(y0, y1) + w0 + 2;
  p.each(minx, miny, maxx, maxy, (x, y, sx, sy) => {
    const ux = (x1 - x0) / L, uy = (y1 - y0) / L;
    let s = ((x - x0) * ux + (y - y0) * uy) / L;
    if (s < 0 || s > 1) return;
    const d = Math.abs((x - x0) * uy - (y - y0) * ux), w = w0 + (w1 - w0) * s;
    if (d > w) return;
    const q = d / w;
    p.blendPx(sx, sy, q < 0.3 ? C[4] : q < 0.62 ? C[3] : C[2], a * (q < 0.62 ? 0.9 : 0.5));
  });
};

export const meta = {
  name: "DSRL underworld hand", desc: "A pale ghost hand surging up from the bottom edge, five fingers reaching with soul lights at their tips, then clenching and dispersing.",
  tags: ["dsrl", "ghost", "hand", "soul", "one-shot"],
  size: [96, 192], density: 2, origin: [48, 184], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2848a8", "#6a9aff", "#c0d8ff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const R = new Rng(o.seed), sd = o.seed * 5;
  const rise = ease.outCubic(clamp(t / 0.7));                       // 솟아오름
  const grip = ease.inOutQuad(clamp((t - 0.85) / 0.2));             // 쥐기
  const fade = 1 - ease.inQuad(clamp((t - 0.95) / 0.23));
  const base = -4, wrist = base - 22 * rise, palm = wrist - 14 * rise;
  const sway = (noise2(t * 3, 0, sd) - 0.5) * 3;
  const A = 0.85 * fade;
  if (rise < 0.08) return;
  // 팔뚝: 아래에서 손목까지, 아래로 갈수록 옅다
  stroke(p, sway * 0.3, base + 4, sway, wrist, 4.5, 5.2, C, A * 0.7);
  // 손바닥
  p.each(-8, palm - 2, 8, wrist + 2, (x, y, sx, sy) => {
    const cx = sway + x * 0, v = (y - palm) / (wrist - palm + 0.01), w = 6.5 - 1.2 * v;
    const d = Math.abs(x - sway);
    if (v < 0 || v > 1 || d > w) return;
    const q = d / w;
    p.blendPx(sx, sy, q < 0.35 ? C[4] : q < 0.7 ? C[3] : C[2], A * (q < 0.7 ? 0.9 : 0.5));
  });
  // 손가락 다섯: 뻗었다가 쥘 때 가운데로 모인다
  const fl = [9, 13, 15, 13.5, 10];
  for (let i = 0; i < 5; i++) {
    const spread = (i - 2) * 0.32 * (1 - grip * 0.85);
    const len = fl[i] * rise * (1 - grip * 0.45);
    const bx = sway + (i - 2) * 2.6, by = palm + 1;
    const wig = Math.sin(t * 9 + i * 1.3) * 0.08 * (1 - grip);
    const ex = bx + Math.sin(spread + wig) * len, ey = by - Math.cos(spread + wig) * len;
    stroke(p, bx, by, ex, ey, i === 0 || i === 4 ? 1.7 : 2.0, 1.0, C, A);
    // 손끝 혼불
    if (rise > 0.6) {
      const tw = 0.6 + 0.4 * Math.sin(t * 20 + i * 2);
      p.blend(ex, ey - 1, WHITE, A * tw);
      p.light(ex, ey - 1, C[3], 0.35 * A * tw);
    }
  }
  p.light(sway, palm, C[2], 0.2 * A);
  // 바닥의 혼 물결: 손이 솟는 자리 둘레로 옅은 반원이 퍼진다
  const u = clamp(t / 0.6);
  if (u < 1) p.each(-22, -6, 22, 2, (x, y, sx, sy) => {
    const r = 4 + 16 * ease.outCubic(u), d = Math.abs(Math.hypot(x, y * 2.4) - r);
    if (d < 1.2) p.blendPx(sx, sy, C[3], 0.7 * (1 - u) * (1 - d / 1.2));
  });
  // 흩어질 때 위로 오르는 혼 조각
  if (t > 0.9) for (let i = 0; i < 7; i++) {
    const st = 0.9 + R.range(0, 0.12), s = clamp((t - st) / 0.3);
    const x0 = sway + R.range(-7, 7), y0 = palm + R.range(-10, 6);
    if (s <= 0 || s >= 1) continue;
    p.blend(x0 + Math.sin(i + s * 6) * 2, y0 - 14 * ease.outQuad(s), s < 0.4 ? WHITE : C[3], (1 - s) * 0.9);
  }
}
