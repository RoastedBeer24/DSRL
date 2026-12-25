// 아우렐리아: 황금 숨결 (0.8초, 원점이 입, 오른쪽을 본다). 입에서 하얀 섬광과 함께 금빛 안개가 부채꼴로 뿜어져 나가며
// 부풀고(가까울수록 희고 멀수록 짙은 금), 안개 속에 금가루가 반짝이며 흩날리고, 가운데로 곧은 빛줄기가 먼저 뻗는다.
// 끝 무렵 안개는 옅어지며 금가루만 남아 떨어진다. 색: palette(금, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurelia golden breath", desc: "A dragon's golden breath: a white flash at the mouth, a cone of gold mist billows outward (white near the mouth, deep gold far away) full of glittering gold dust, a straight bright core shoots ahead first, then the mist thins and the glitter drifts down.",
  tags: ["dsrl", "gold", "breath", "one-shot"],
  size: [320, 300], density: 2, origin: [16, 150], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a3806", "#a87010", "#e8b028", "#ffe070", "#fff8d8"], half: 0.56, len: 140, seed: 9,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, H = o.half, L = o.len;
  if (t >= D - 0.01) return;
  const end = 1 - ease.inQuad(clamp((t - 0.45) / 0.34));
  // 안개 덩이: 0~0.4초 동안 입에서 차례로 나와 부채꼴 안으로 퍼지며 부푼다
  const N = 72;
  for (let i = 0; i < N; i++) {
    const R = rng(o.seed, i);
    const st = (i / N) * 0.36 + R.range(0, 0.03);
    if (t < st) continue;
    const tt = t - st;
    const a = R.range(-H, H) * (0.4 + 0.6 * Math.min(1, tt / 0.15));
    const sp = R.range(0.75, 1.0) * L / 0.42;
    const d = sp * (1 - Math.exp(-tt / 0.13)) * 0.42 * 1.05;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    const r = 2 + d * 0.1 + R.range(0, 2);
    const life = clamp(1 - tt / R.range(0.4, 0.55));
    if (life <= 0) continue;
    const far = clamp(d / L);
    const cIn = far < 0.25 ? C[4] : far < 0.55 ? C[3] : C[2];
    const cOut = far < 0.3 ? C[3] : far < 0.65 ? C[2] : C[1];
    p.disc(x, y, r, (dd) => (dd < 0.5 ? cIn : cOut), (dd) => (1 - dd * dd) * 0.5 * life * end);
  }
  // 가운데 빛줄기 (먼저 뻗고 줄어든다)
  const cl = L * ease.outQuart(clamp(t / 0.14)) * 0.75, ck = 1 - clamp((t - 0.12) / 0.3);
  if (ck > 0) {
    for (let x = 0; x <= cl; x++) {
      const w = 2.2 * (1 - x / (cl + 1)) * ck + 0.3;
      for (let y = -Math.ceil(w); y <= Math.ceil(w); y++) {
        if (Math.abs(y) > w) continue;
        p.blend(x, y, Math.abs(y) < w * 0.5 ? WHITE : C[3], ck * (1 - 0.5 * x / cl));
      }
      if (x % 8 === 0) p.light(x, 0, C[3], 0.3 * ck);
    }
  }
  // 입의 섬광
  if (t < 0.14) {
    const fr = 9 * (1 - t / 0.14) + 2;
    p.each(-fr, -fr, fr, fr, (x, y, sx, sy) => {
      const dd = Math.hypot(x, y) / fr;
      if (dd < 1) p.blendPx(sx, sy, dd < 0.5 ? WHITE : C[4], (1 - dd) * 0.95);
    });
  }
  p.light(4, 0, C[4], 0.6 * (1 - clamp(t / 0.4)));
  // 금가루: 안개를 따라 날다가 끝 무렵 천천히 떨어지며 깜빡인다
  for (let i = 0; i < 40; i++) {
    const R = rng(o.seed, 200 + i);
    const st = R.range(0.02, 0.38);
    if (t < st) continue;
    const tt = t - st;
    const a = R.range(-H * 1.05, H * 1.05), dmax = R.range(0.3, 1.05) * L;
    const d = dmax * (1 - Math.exp(-tt / 0.18));
    const x = Math.cos(a) * d, y = Math.sin(a) * d + 18 * tt * tt;
    const al = clamp(1 - (tt - 0.25) / 0.3);
    if (al <= 0) continue;
    const tw = Math.sin(tt * 38 + i * 2.1);
    if (tw > 0.4) { p.blend(x, y, WHITE, al); p.blend(x - 1, y, C[3], al * 0.7); p.blend(x + 1, y, C[3], al * 0.7); p.blend(x, y - 1, C[3], al * 0.7); p.blend(x, y + 1, C[3], al * 0.7); }
    else p.blend(x, y, tw > -0.3 ? C[4] : C[3], al * 0.9);
  }
}
