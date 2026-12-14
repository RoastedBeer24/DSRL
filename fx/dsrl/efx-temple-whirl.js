// 가라앉은 신전: 거품 감옥의 소용돌이 (감옥이 맺힐 때, 기체 둘레. 게임이 적 아래에 크기를 맞춰 깐다).
// 바깥 큰 물결 고리가 안쪽으로 조여 들고, 그 위를 물살 호 여러 줄기가 돌며 따라 들어온다. 물빛 반짝임이 호를 타고 돈다.
// 거품(탄)이 맺혀 조여 오는 0.6~1.3초와 맞춘다. 판정 없는 바닥 그림이라 옅게. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";

// 매끈한 호: 반지름 r, 굵기 w, 각도 a0 에서 len 만큼. a0+len 쪽이 머리(하양), a0 쪽 꼬리로 갈수록 가늘고 옅어진다
const sarc = (p, r, w, a0, len, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  let g = Math.atan2(y, x) - a0;
  g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2;
  if (g > len) return;
  const u = 1 - g / len, ww = w * (1 - u * 0.7), d = Math.abs(Math.hypot(x, y) - r);
  if (d < ww) p.blendPx(sx, sy, u < 0.15 ? WHITE : c, a * (1 - d / ww) * (1 - u));
});
const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL temple whirl", desc: "A water prison closing in: a big ripple ring tightening while current arcs swirl inward with glints riding them, laid on the floor around the target.",
  tags: ["dsrl", "water", "whirlpool", "one-shot"],
  size: [96, 96], origin: [48, 48], duration: 1.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#062030", "#0a6a8a", "#3ad0f0", "#a8f4ff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const fin = clamp((k - 0.7) / 0.28), fade = 1 - ease.inQuad(fin), born = ease.outCubic(clamp(t / 0.25));
  // 바깥 고리: 크게 나타나 조여 든다
  const rr = 44 - 13 * ease.inOutQuad(clamp(k / 0.75));
  sring(p, rr, 1.5, C[3], 0.95 * born * fade);
  sring(p, rr + 3, 1.0, C[2], 0.45 * born * fade);
  // 물살 호: 돌면서 안쪽으로 감겨 든다
  for (let i = 0; i < 6; i++) {
    const a0 = (i / 6) * Math.PI * 2 + R.range(-0.3, 0.3), r0 = R.range(30, 40), st = R.range(0, 0.15);
    const s = clamp((k - st) / 0.8);
    if (s <= 0 || s >= 1) continue;
    const r = r0 - 12 * ease.inOutQuad(s), rot = a0 + 2.6 * ease.outQuad(s);
    const al = Math.sin(Math.PI * s) * 0.95;
    const L = 1.2 + 0.4 * Math.sin(i * 2.1);
    sarc(p, r, 2.0, rot - L, L, C[3], al);
    // 반짝임이 호의 머리를 탄다
    const hx = Math.cos(rot) * r, hy = Math.sin(rot) * r;
    p.blend(hx, hy, WHITE, al);
    p.light(hx, hy, C[3], 0.3 * al);
  }
  // 고리를 따라 도는 물빛 점
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + k * 3.2 + R.range(0, 0.5), tw = Math.sin(t * 22 + i * 1.7);
    if (tw < 0.2) continue;
    p.blend(Math.cos(a) * rr, Math.sin(a) * rr, WHITE, 0.8 * born * fade * tw);
  }
  // 가운데 옅은 물빛 (안쪽이 물에 잠긴 느낌)
  p.disc(0, 0, rr - 2, C[2], 0.1 * born * fade);
}
