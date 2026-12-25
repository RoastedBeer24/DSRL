// 용암 용의 둥지: 용암이 분출한다. 용암 수면이 하얗게 달아오르며 부풀고, 위로 용암 물줄기와 덩어리가 솟구쳐
// 포물선으로 떨어지고, 검은 연기가 오른다. 위를 본다(바닥이 아래). 이그나 불기둥이 솟는 순간, 거북 연쇄 분화. 0.8초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dragon erupt", desc: "A lava eruption facing up: the lava surface swells white-hot, a fountain of lava jets and globs bursts up and falls back in arcs, black smoke rises.",
  tags: ["dsrl", "dragon", "lava", "one-shot"],
  size: [192, 160], density: 2, origin: [96, 136], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0a08", "#a8240e", "#ff6a1a", "#ffb43a", "#fff0a0"], seed: 3 },
};

const SMOKE = hex("#2a1a1e"), SMOKE2 = hex("#4a3434");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 용암 수면의 부푼 둔덕 (납작한 반타원)
  const sw = Math.sin(Math.PI * clamp(k / 0.7));
  if (sw > 0) {
    const rx = 8 + 6 * sw, ry = 5 * sw;
    p.each(-rx, -ry, rx, 2, (x, y, sx, sy) => {
      const d = Math.hypot(x / rx, Math.min(0, y) / Math.max(ry, 0.5));
      if (d > 1) return;
      const c = d < 0.35 ? C[4] : d < 0.65 ? C[3] : d < 0.88 ? C[2] : C[1];
      p.blendPx(sx, sy, c, 0.95 * sw);
    });
    p.glow(0, -2, 18, C[2], 0.55 * sw);
  }
  // 물줄기: 가운데로 굵게, 옆은 가늘게 솟았다 꺼진다
  const rise = Math.sin(Math.PI * clamp(k / 0.55));
  for (let i = 0; i < 5; i++) {
    const bx = (i - 2) * 3, lean = (i - 2) * 0.22, H = (i === 2 ? 30 : 18 - Math.abs(i - 2) * 3) * rise, w0 = i === 2 ? 2.6 : 1.6;
    for (let j = 0; j <= H; j++) {
      const q = j / Math.max(H, 1), w = w0 * (1 - q * 0.6);
      for (let v = -w; v <= w; v += 0.5) {
        const c = Math.abs(v) < w * 0.35 ? (q < 0.5 ? C[4] : C[3]) : C[2];
        p.blend(bx + lean * j + v, -j, c, 0.95 * rise * (1 - q * 0.3));
      }
    }
  }
  // 덩어리: 위로 솟구쳐 떨어진다
  for (let i = 0; i < 9; i++) {
    const a = -Math.PI / 2 + R.range(-0.8, 0.8), sp = R.range(80, 135), st = R.range(0, 0.12);
    const tt = t - st;
    if (tt <= 0) continue;
    const x = Math.cos(a) * sp * tt, y = Math.sin(a) * sp * tt + 0.5 * 360 * tt * tt;
    if (y > 2) continue;
    const s = clamp(tt / (D - st)), r = R.range(0.9, 1.7);
    p.disc(x, y, r + 0.6, C[1], 1 - s * 0.5);
    p.disc(x, y, r, s < 0.4 ? C[4] : C[3], 1 - s * 0.5);
    p.light(x, y, C[2], 0.3);
  }
  // 검은 연기: 늦게 오르며 부푼다
  for (let i = 0; i < 4; i++) {
    const st = R.range(0.2, 0.4), u = clamp((t - st) / (D - st));
    if (u <= 0 || u >= 1) continue;
    const x = R.range(-6, 6) + Math.sin(u * 4 + i) * 2, y = -8 - u * R.range(18, 28), r = 2 + 4 * u;
    p.disc(x, y, r, (dd, an) => (Math.sin(an) < -0.3 && dd > 0.5 ? SMOKE2 : SMOKE), 0.6 * (1 - u));
  }
}
