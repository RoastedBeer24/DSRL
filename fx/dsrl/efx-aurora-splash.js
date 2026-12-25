// 오로라 빙하 성채 중간보스 빙하 고래 수인: 물기둥이 솟는 자리의 물보라. 위로 왕관처럼 튀는 물줄기,
// 포물선으로 떨어지는 물방울, 옆으로 번지는 거품 고리. 위를 본다(바닥에서 솟는 쪽이 위). 0.7초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL aurora splash", desc: "A water spout splash facing up: a crown of water jets, droplets falling on arcs, a foam ring spreading flat.",
  tags: ["dsrl", "aurora", "water", "one-shot"],
  size: [152, 128], density: 2, origin: [76, 104], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#081830", "#1c76bc", "#5aa0e0", "#c4ecff", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  // 거품 고리: 납작한 타원이 퍼진다
  if (k < 0.7) {
    const u = k / 0.7, rx = 4 + 18 * ease.outExpo(u), ry = rx * 0.3;
    p.each(-rx - 2, -ry - 2, rx + 2, ry + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x / rx, y / ry) - 1) * rx;
      if (d < 1.3) p.blendPx(sx, sy, u < 0.3 ? WHITE : C[3], (1 - u) * (1 - d / 1.3));
    });
  }
  // 물줄기 왕관: 위로 솟았다 가라앉는 가는 기둥들
  const rise = Math.sin(Math.PI * clamp(k / 0.65));
  for (let i = 0; i < 7; i++) {
    const bx = (i - 3) * 3.2 + R.range(-1, 1), lean = (i - 3) * 0.28, H = (i === 3 ? 26 : R.range(12, 20)) * rise;
    for (let j = 0; j <= H; j++) {
      const q = j / Math.max(H, 1), x = bx + lean * j, w = (1.4 - q) * 1.2;
      for (let v = -w; v <= w; v += 0.5) p.blend(x + v, -j, q > 0.8 || Math.abs(v) < 0.4 ? (q > 0.8 ? WHITE : C[3]) : C[2], (0.85 - 0.3 * q) * rise);
    }
  }
  if (k < 0.15) p.glow(0, -6, 16, C[3], 0.5 * (1 - k / 0.15));
  // 물방울: 포물선으로 튀어 떨어진다
  for (let i = 0; i < 12; i++) {
    const a = -Math.PI / 2 + R.range(-1.1, 1.1), sp = R.range(60, 110), st = R.range(0, 0.12);
    const tt = t - st;
    if (tt <= 0) continue;
    const x = Math.cos(a) * sp * tt, y = Math.sin(a) * sp * tt + 0.5 * 320 * tt * tt;
    if (y > 2) continue;
    const s = clamp(tt / (D - st));
    p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s * 0.6);
    p.blend(x, y + 1, C[2], 0.6 * (1 - s));
    p.light(x, y, C[2], 0.15);
  }
}
