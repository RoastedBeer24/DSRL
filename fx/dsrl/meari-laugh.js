// 메아리: 웃음 박자 (0.5초). 웃음소리 한 마디마다 메아리 몸과 터질 자리에서.
// 가운데에서 들쭉날쭉한(톱니) 웃음 물결 고리 둘이 하양·창백한 금빛으로 퍼지고, 처음에 하얀 초승달 웃음이 번쩍인다.
// 색: palette(하양), gold(금빛)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari laugh beat", desc: "A jagged sawtooth laugh ripple in white and pale gold spreading from the center, with a white crescent grin flashing first.",
  tags: ["dsrl", "dokkaebi", "sound", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"],
    gold: ["#7a6420", "#f0d890", "#fff8dc"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), G = fit(o.gold, 3), k = t / meta.duration;
  if (k >= 0.99) return;
  for (let r = 0; r < 2; r++) {
    const kk = clamp((k - r * 0.18) / 0.82);
    if (kk <= 0 || kk >= 1) continue;
    const R = 4 + 23 * ease.outCubic(kk), a = (1 - kk) * 0.95, n = 14 + r * 4, rot = r * 0.3 + k * 0.6;
    p.each(-R - 3, -R - 3, R + 3, R + 3, (x, y, sx, sy) => {
      const ang = Math.atan2(y, x) + rot, saw = ((ang / (Math.PI * 2)) * n % 1 + 1) % 1;
      const rr = R + (saw - 0.5) * 3.2 * (1 - kk * 0.5);
      if (Math.abs(Math.hypot(x, y) - rr) < 0.65) p.blendPx(sx, sy, r ? G[1] : (kk < 0.3 ? WHITE : P[3]), a);
    });
  }
  if (k < 0.35) {
    const f = 1 - k / 0.35, w = 4 + 5 * ease.outCubic(clamp(k / 0.15));
    p.each(-w - 1, -2, w + 1, 5, (x, y, sx, sy) => {
      const q = x / w; if (Math.abs(q) > 1) return;
      const top = 0.5 - 1.8 * q * q, bot = 0.5 + 3 * (1 - q * q);
      if (y >= top && y <= bot) p.blendPx(sx, sy, y < top + 1 ? WHITE : G[2], 0.9 * f);
    });
  }
}
