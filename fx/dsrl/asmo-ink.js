// 아스모: 잉크 얼룩 (1.0초). 원점이 떨어진 자리 (위에서 내려다본 모습). 떨어질 자리에 그림자 고리가 조여 들며 먹빛 방울이 떨어져 철퍽 부딪히고,
// 꽃잎처럼 울퉁불퉁한 보랏빛 얼룩이 번지며 자홍 테가 빛난다. 가는 잉크 줄기가 사방으로 튀어 끝에 방울이 앉고,
// 얼룩은 천천히 스며들며 사라진다. 마도서에서 잉크를 털 때, 번지는 얼룩의 떨어질 자리, 바닥 연출에 쓴다.
// 색: palette(자홍 테, 어두운 → 밝은), ink(먹빛, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng, noise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL asmo ink splat", desc: "A dark ink drop falls and splats: a ragged violet puddle spreads with a glowing magenta rim, droplets arc out and land as tiny stains, then the puddle soaks away.",
  tags: ["dsrl", "ink", "splash", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"],
    ink: ["#0c0612", "#1e0c2e", "#3a1a5a", "#7a4ac0"], seed: 11,
  },
};

const HIT = 0.18;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), I = fit(o.ink, 4), D = meta.duration;
  if (t >= D - 0.01) return;
  const R = rng(o.seed);
  if (t < HIT) {
    // 떨어지는 방울 (꼬리가 위로)
    const k = ease.inQuad(t / HIT), y = -12 + 12 * k;
    // 떨어질 자리에 그림자 고리가 조여 든다
    p.ring(0, 0, 9 - 6 * k, 1, I[2], 1);
    p.each(-3, y - 8, 3, y + 3, (x, yy, sx, sy) => {
      const dy = yy - y, w = dy > 0 ? 2.6 - dy * 0.6 : 2.6 + dy * 0.28;
      if (Math.abs(x) > w || dy > 3) return;
      p.blendPx(sx, sy, Math.abs(x) > w - 0.9 ? C[2] : I[1], 1);
    });
    p.blend(-1, y - 1, WHITE, 0.9);
    return;
  }
  const u = (t - HIT) / (D - HIT);
  const spread = ease.outBack(clamp(u / 0.22)), sink = ease.inQuad(clamp((u - 0.45) / 0.55));
  const Rr = 10 * spread * (1 - 0.3 * sink), fade = 1 - sink, ph = R.range(0, 6);
  // 위에서 본 얼룩: 꽃잎처럼 울퉁불퉁한 둥근 웅덩이. 왼쪽 위가 밝은 자홍 테, 속은 먹빛
  const rad = (a) => Rr * (1 + 0.16 * Math.sin(a * 7 + ph) + 0.08 * Math.sin(a * 3 - ph) + 0.1 * (noise(a * 1.7 + 4, o.seed) - 0.5));
  p.each(-Rr * 1.5, -Rr * 1.5, Rr * 1.5, Rr * 1.5, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / Math.max(rad(Math.atan2(y, x)), 0.1);
    if (d > 1) return;
    const lit = x + y < 0;
    const c = d > 0.8 ? (lit ? C[3] : C[2]) : d > 0.6 ? I[2] : d > 0.3 ? I[1] : I[0];
    p.blendPx(sx, sy, c, fade);
  });
  if (Rr > 3) { p.blend(-Rr * 0.4, -Rr * 0.45, WHITE, 0.85 * fade); p.blend(-Rr * 0.4 + 1, -Rr * 0.45, C[3], 0.6 * fade); }
  p.light(0, 0, C[2], 0.35 * fade);
  // 부딪히는 순간 번쩍임
  if (u < 0.12) p.each(-9, -9, 9, 9, (x, y, sx, sy) => { const d = Math.hypot(x, y); if (d < 9) p.blendPx(sx, sy, d < 3 ? WHITE : C[3], 0.85 * (1 - u / 0.12) * (1 - d / 9)); });
  // 튄 자국: 가는 잉크 줄기가 뻗고 끝에 방울이 앉는다
  for (let i = 0; i < 7; i++) {
    const a = ph + i * Math.PI * 2 / 7 + R.range(-0.3, 0.3), L = Rr * R.range(1.3, 1.9), g = ease.outCubic(clamp(u / 0.25));
    for (let l = Rr * 0.8; l < L * g; l += 0.7) p.blend(Math.cos(a) * l, Math.sin(a) * l, l > L * 0.8 ? C[2] : I[2], fade * 0.9);
    const ex = Math.cos(a) * L * g, ey = Math.sin(a) * L * g;
    p.blend(ex, ey, I[1], fade); p.blend(ex + 1, ey, C[2], fade); p.blend(ex, ey + 1, C[1], fade);
    p.light(ex, ey, C[2], 0.15 * fade);
  }
}
