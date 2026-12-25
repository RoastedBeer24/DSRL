// 태엽 공중 도시: 되감기 (엘리제 2구역 겹, 톱니 고리가 퍼질 자리·되감기는 순간). 작은 시계판이 나타나고
// 분침·시침이 거꾸로(반시계) 휙휙 돌며, 판 둘레에 반시계로 도는 화살 호 셋이 감겨 든다. 끝에 한 번 째깍 번쩍. 0.7초.
// 금빛 팔레트, 판은 옅게. flip 으로 시계 방향(다시 흐름)이 된다.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 호: a0 에서 len 만큼 (반시계 쪽이 머리: 각도가 줄어드는 쪽)
const arc = (p, r, w, a0, len, C, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  let g = a0 - Math.atan2(y, x);
  g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2;
  if (g > len) return;
  const u = g / len, d = Math.abs(Math.hypot(x, y) - r), ww = w * (0.4 + 0.6 * (1 - u));
  if (d < ww) p.blendPx(sx, sy, u < 0.12 ? WHITE : u < 0.5 ? C[3] : C[2], a * (1 - u) * (1 - d / ww));
});
const hand = (p, ang, L, c, a) => {
  for (let i = 0; i <= L * 2; i++) {
    const s = i / 2;
    p.blend(Math.cos(ang) * s, Math.sin(ang) * s, s > L - 2 ? WHITE : c, a);
  }
};

export const meta = {
  name: "DSRL clockwork rewind", desc: "A small clock face appears, its hands whirl backwards while three arrow arcs wind around it counter-clockwise, ending in a bright tick.",
  tags: ["dsrl", "clock", "time", "rewind", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1e06", "#8a6210", "#ffc860", "#fff0b0", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const dir = o.flip ? -1 : 1;
  const born = ease.outBack ? ease.outBack(clamp(t / 0.15)) : ease.outCubic(clamp(t / 0.15));
  const fade = 1 - ease.inQuad(clamp((k - 0.7) / 0.27));
  const r = 13 * born, a = fade;
  // 판: 옅은 원과 눈금 열둘
  p.disc(0, 0, r, C[1], 0.25 * a);
  sring(p, r, 1.1, C[3], 0.9 * a);
  for (let i = 0; i < 12; i++) {
    const g = (i / 12) * Math.PI * 2, L = i % 3 === 0 ? 3 : 1.5;
    for (let q = 0; q < L; q++) p.blend(Math.cos(g) * (r - 1.5 - q), Math.sin(g) * (r - 1.5 - q), C[3], 0.8 * a);
  }
  // 거꾸로 도는 바늘 (처음엔 빠르게, 끝에 멈칫)
  const spin = ease.outCubic(clamp(t / 0.55));
  hand(p, -Math.PI / 2 - dir * spin * Math.PI * 4, r * 0.75, C[3], a);
  hand(p, -Math.PI / 2 - dir * spin * Math.PI * 0.8, r * 0.5, C[2], a);
  p.disc(0, 0, 1.5, WHITE, a);
  // 감겨 드는 화살 호 셋
  for (let j = 0; j < 3; j++) {
    const s = clamp((t - j * 0.05) / 0.55);
    if (s <= 0 || s >= 1) continue;
    const rr = r + 9 - 5 * ease.inOutQuad(s), a0 = (j / 3) * Math.PI * 2 - dir * s * Math.PI * 2.2;
    if (dir > 0) arc(p, rr, 2.0, a0, 1.3, C, Math.sin(Math.PI * s));
    else {
      // 시계 방향: 거울로 그린다
      p.each(-rr - 3, -rr - 3, rr + 3, rr + 3, (x, y, sx, sy) => {
        let g = Math.atan2(y, x) - a0;
        g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2;
        if (g > 1.3) return;
        const u = g / 1.3, d = Math.abs(Math.hypot(x, y) - rr), ww = 2.0 * (0.4 + 0.6 * (1 - u));
        if (d < ww) p.blendPx(sx, sy, u < 0.12 ? WHITE : u < 0.5 ? C[3] : C[2], Math.sin(Math.PI * s) * (1 - u) * (1 - d / ww));
      });
    }
  }
  // 째깍: 끝에 한 번 번쩍
  const tk = clamp((t - 0.52) / 0.12);
  if (tk > 0 && tk < 1) {
    sring(p, r + 2 + 8 * tk, 1.4 * (1 - tk) + 0.5, WHITE, 0.9 * (1 - tk));
    p.light(0, 0, C[3], 0.5 * (1 - tk));
  }
  p.light(0, 0, C[2], 0.2 * a);
}
