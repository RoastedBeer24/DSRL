// 바리의 멸망꽃: 검붉은 큰 꽃이 소리 없이 피었다가 안쪽부터 타들어 가며 지고, 꽃잎이 떨어지는 순간 자리에 붉은 빛이 터진다. 1.1초 (터지는 때 0.62초).
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bari doom flower", desc: "A flower of ruin: long black petals rimmed in crimson curl open like a spider lily, burn from the heart outward, then collapse into a crimson flash as the petals fall.",
  tags: ["dsrl", "dokkaebi", "flower", "shadow", "one-shot"],
  size: [220, 220], density: 2, origin: [110, 110], duration: 1.1, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#140610", "#5a0a20", "#e0243c", "#ff9a78", "#fff0d8"], seed: 9 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), B = 0.62;
  if (t > 1.07) return;
  const op = ease.outCubic(clamp(t / 0.42)), burn = clamp((t - 0.3) / (B - 0.3)), out = clamp((t - B) / 0.45);
  // 꽃무릇처럼 휘는 긴 꽃잎 열둘 (바깥 일곱, 안쪽 다섯)
  for (const [n, L, W, off] of [[7, 44, 7, 0], [5, 30, 6, 0.4]]) for (let i = 0; i < n; i++) {
    const a0 = off + i * Math.PI * 2 / n, sp = R.range(-0.12, 0.12), fall = out * R.range(16, 34), dx = Math.cos(a0) * out * 14;
    if (out >= 1) continue;
    for (let s = 0; s <= 1; s += 0.012) {
      const r = L * op * s, a = a0 + sp + s * s * 0.95 * op, x = Math.cos(a) * r + dx, y = Math.sin(a) * r + fall * s, w = W * Math.sin(Math.PI * Math.min(1, s * 0.92 + 0.06)) * (1 - out * 0.7) * op;
      if (s < burn * 0.55 - 0.05) continue;
      const nx = -Math.sin(a), ny = Math.cos(a), hot = s < burn * 0.55 + 0.1;
      for (let v = -w; v <= w; v += 0.5) p.blend(x + nx * v, y + ny * v, hot ? C[3] : Math.abs(v) > w - 1.2 ? C[2] : Math.abs(v) < 0.6 ? C[1] : C[0], 1 - out);
    }
  }
  // 꽃술: 가늘게 뻗은 붉은 실
  for (let i = 0; i < 12; i++) {
    const a0 = i * Math.PI * 2 / 12 + 0.2, L = 50 * op * (1 - out);
    for (let s = 0.15; s < 1; s += 0.02) p.blend(Math.cos(a0 - s * 0.5) * L * s, Math.sin(a0 - s * 0.5) * L * s, C[2], 0.8 * (1 - out));
    if (out < 1) p.disc(Math.cos(a0 - 0.5) * L, Math.sin(a0 - 0.5) * L, 1.3, C[4], 1 - out);
  }
  // 심지: 모여들다 터진다
  if (t < B) { const q = 3 + 5 * burn; p.disc(0, 0, q + 2, C[2], 0.8 * op); p.disc(0, 0, q * 0.7, C[4], op); }
  else {
    const f = 1 - clamp((t - B) / 0.3), rr = 10 + 40 * ease.outCubic(out);
    p.each(-54, -54, 54, 54, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - rr) / (7 * (1 - out) + 0.4);
      if (d <= 1) p.blendPx(sx, sy, d < 0.4 ? C[4] : d < 0.7 ? C[3] : C[2], (1 - out) * (1.1 - d * 0.6));
    });
    if (f > 0) { p.disc(0, 0, 26 * f + 4, C[2], 0.7 * f); p.disc(0, 0, 17 * f + 3, C[3], f); p.disc(0, 0, 10 * f + 2, WHITE, f); }
    for (let i = 0; i < 34; i++) {
      const a = R.range(0, Math.PI * 2), v = R.range(24, 52), d = 6 + v * ease.outCubic(out);
      p.disc(Math.cos(a) * d, Math.sin(a) * d + 12 * out * out, 2.2 * (1 - out) + 0.3, i % 3 ? C[2] : C[3], 1 - out);
    }
  }
}
