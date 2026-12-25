// 메아리: 발자국이 되울리는 순간 (0.45초. 원점이 발자국). 지나온 길을 되짚는 메아리가 발자국을 밟을 때.
// 바닥에 납작한 메아리 물결(타원) 두 겹이 퍼지고, 처음에 창백한 금빛 범 발톱 자국 셋이 번쩍 긁힌다.
// 색: palette(물결), claw(발톱)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari echo step", desc: "Flat echo ripples spreading on the floor from a footprint, with three pale gold claw scratches flashing at the start.",
  tags: ["dsrl", "dokkaebi", "impact", "one-shot"],
  size: [68, 44], density: 2, origin: [34, 22], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"],
    claw: ["#7a6420", "#f0d890", "#fff8dc"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), G = fit(o.claw, 3), k = t / meta.duration;
  if (k >= 0.99) return;
  for (let r = 0; r < 2; r++) {
    const kk = clamp((k - r * 0.22) / 0.78);
    if (kk <= 0 || kk >= 1) continue;
    const rx = 3 + 13 * ease.outCubic(kk), ry = rx * 0.48, a = (1 - kk) * (r ? 0.6 : 0.9);
    p.each(-rx - 1, -ry - 1, rx + 1, ry + 1, (x, y, sx, sy) => {
      const d = Math.hypot(x / rx, y / ry);
      if (Math.abs(d - 1) * rx < 0.6) p.blendPx(sx, sy, r ? P[2] : P[3], a);
    });
  }
  if (k < 0.45) {
    const f = 1 - k / 0.45, L = 3 + 4 * ease.outCubic(clamp(k / 0.15));
    for (let i = -1; i <= 1; i++) {
      for (let s = -L; s <= L; s += 0.5) {
        const x = i * 3 + s * 0.45, y = s * 0.9 - 1;
        p.blend(x, y, Math.abs(s) < L * 0.4 ? WHITE : G[1], 0.95 * f);
      }
    }
  }
}
