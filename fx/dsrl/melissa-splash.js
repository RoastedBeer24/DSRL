// 멜리사: 꿀 튐 (0.6초. 원점이 터진 자리). 꿀 칸이 터지거나 꿀 덩이가 떨어진 자리.
// 하얀 빛 뒤 끈적한 꿀 왕관이 솟았다 주저앉고, 굵은 꿀 방울이 포물선을 그리며 튀어 떨어진다(꼬리를 끌며 늘어진다).
// 가운데에 번들거리는 꿀 웅덩이가 잠깐 남았다가 스며든다. 방울과 웅덩이에 하얀 윤기.
// 색: palette(꿀, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa honey splash", desc: "A sticky honey splash: a white pop, a gooey honey crown rising and slumping, fat droplets arcing out with stretched tails, a glossy puddle that lingers and soaks away.",
  tags: ["dsrl", "water", "impact", "one-shot"],
  size: [80, 72], density: 2, origin: [40, 40], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a2a04", "#b0600a", "#f0a020", "#ffd060", "#fff2c0"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  // 웅덩이: 납작한 타원, 위가 밝고 가장자리가 어둡다
  const pr = 4 + 6 * ease.outCubic(clamp(t / 0.2)), pa = 1 - ease.inQuad(clamp((t - 0.25) / 0.33));
  p.each(-pr - 1, -pr * 0.6 - 1, pr + 1, pr * 0.6 + 1, (x, y, sx, sy) => {
    const e = (x / pr) ** 2 + (y / (pr * 0.55)) ** 2;
    if (e > 1) return;
    p.blendPx(sx, sy, e > 0.7 ? C[1] : y < -pr * 0.15 ? C[3] : C[2], pa * (e > 0.7 ? 0.9 : 0.8));
  });
  p.blend(-pr * 0.35, -pr * 0.2, WHITE, pa * 0.9); p.blend(-pr * 0.35 + 1, -pr * 0.2, C[4], pa * 0.7);
  // 왕관: 끈적한 꿀 기둥이 둘레에서 솟았다 주저앉는다
  const ck = clamp(t / 0.32), ch = Math.sin(ck * Math.PI) * 6;
  if (ck < 1) for (let i = 0; i < 7; i++) {
    const a = Math.PI + (i / 6) * Math.PI, x = Math.cos(a) * (pr * 0.9), y0 = Math.sin(a) * pr * 0.4;
    const h = ch * (0.6 + 0.4 * Math.sin(i * 2.3));
    for (let y = 0; y < h; y++) p.blend(x, y0 - y, y > h - 1.5 ? C[4] : C[2], 0.95 * (1 - ck * 0.4));
    p.blend(x, y0 - h - 1, WHITE, 0.8 * (1 - ck));
  }
  // 섬광
  if (t < 0.06) p.disc(0, 0, 6, WHITE, 0.85);
  // 방울: 포물선 + 늘어진 꼬리
  const R = rng(o.seed);
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + R.range(-1.4, 1.4), sp = R.range(40, 70), st = R.range(0, 0.05), sz = R.range(0.8, 1.6);
    if (t < st) continue;
    const tt = t - st, x = Math.cos(a) * sp * tt, y = Math.sin(a) * sp * tt + 120 * tt * tt;
    const vx = Math.cos(a) * sp, vy = Math.sin(a) * sp + 240 * tt, vl = Math.hypot(vx, vy) || 1;
    const fade = 1 - ease.inQuad(clamp(tt / (D - st - 0.02)));
    for (let s = 0; s < 3; s++) p.blend(x - vx / vl * s, y - vy / vl * s, s === 0 ? C[3] : C[2], fade * (1 - s * 0.3));
    if (sz > 1.2) { p.blend(x + 1, y, C[2], fade); p.blend(x, y + 1, C[1], fade); }
    p.blend(x, y, sz > 1.2 ? WHITE : C[4], fade * 0.9);
    p.light(x, y, C[2], 0.2 * fade);
  }
  p.light(0, 0, C[3], 0.5 * (1 - k));
}
