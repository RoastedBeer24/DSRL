// 아우렐리아: 반짝임 (0.5초, 원점이 빛나는 곳). 포즈·반사·금화가 떨어질 때 쓴다. 가운데가 하얗게 번쩍이며
// 가로·세로로 긴 빛살 넷과 짧은 대각 빛살 넷이 뻗었다가 살짝 돌며 줄어들고, 둘레에 작은 별가루가 흩어져 깜빡인다.
// 색: palette(금, 어두운 → 밝은), gem(루비·에메랄드 별가루)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurelia glint", desc: "A jewel-like glint: a white flash with four long cross rays and four short diagonal rays that twist slightly and shrink, ringed by twinkling gold, ruby and emerald star dust.",
  tags: ["dsrl", "gold", "sparkle", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#6a4808", "#c08a18", "#ffd24a", "#fff2b0", "#ffffff"],
    gem: ["#ff3a5a", "#2adf8a"], seed: 3,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gem, 2), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  const grow = ease.outBack ? ease.outBack(clamp(t / 0.1)) : ease.outQuart(clamp(t / 0.1));
  const fade = 1 - ease.inQuad(clamp((t - 0.12) / (D - 0.14)));
  const rot = 0.25 * k;
  // 빛살
  const ray = (ang, L, w) => {
    const c = Math.cos(ang), s = Math.sin(ang);
    for (let d = 0; d <= L; d += 0.5) {
      const hw = w * (1 - d / L);
      for (let q = -Math.ceil(hw); q <= Math.ceil(hw); q++) {
        if (Math.abs(q) > hw + 0.2) continue;
        const x = c * d - s * q * 0.6, y = s * d + c * q * 0.6;
        const core = Math.abs(q) < hw * 0.45;
        p.blend(x, y, core ? (d < L * 0.5 ? WHITE : C[3]) : C[2], fade * (core ? 1 : 0.8));
      }
    }
    p.light(c * L * 0.5, s * L * 0.5, C[3], 0.25 * fade);
  };
  for (let i = 0; i < 4; i++) ray(rot + i * Math.PI / 2, 19 * grow * (0.55 + 0.45 * fade), 1.6);
  for (let i = 0; i < 4; i++) ray(rot + Math.PI / 4 + i * Math.PI / 2, 8 * grow * fade, 1.1);
  // 가운데 섬광
  const fr = 4.5 * grow * (0.4 + 0.6 * fade);
  p.each(-fr, -fr, fr, fr, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / fr;
    if (d > 1) return;
    p.blendPx(sx, sy, d < 0.55 ? WHITE : C[3], fade * (d < 0.55 ? 1 : 0.7));
  });
  p.light(0, 0, C[4], 0.8 * fade);
  // 별가루
  for (let i = 0; i < 9; i++) {
    const R = rng(o.seed, i);
    const a = R.range(0, Math.PI * 2), r0 = R.range(6, 10), r1 = R.range(13, 20), st = R.range(0, 0.12);
    if (t < st) continue;
    const q = ease.outCubic(clamp((t - st) / 0.35)), d = r0 + (r1 - r0) * q;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    const tw = Math.sin((t - st) * 40 + i) > 0;
    const col = i % 3 === 0 ? G[0] : i % 3 === 1 ? G[1] : C[3];
    const al = (1 - q) * 0.95;
    p.blend(x, y, tw ? WHITE : col, al);
    if (tw) { p.blend(x - 1, y, col, al * 0.8); p.blend(x + 1, y, col, al * 0.8); p.blend(x, y - 1, col, al * 0.8); p.blend(x, y + 1, col, al * 0.8); }
  }
}
