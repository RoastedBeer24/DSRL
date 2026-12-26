// 톱날 베기: 오른쪽(+x)으로 길게 그은 붉은 상처. 가장자리가 톱니로 찢기고 꽃잎이 튄다. 0.4초. 길이 150, 원점은 가운데.
import { fit, ease, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild cut", desc: "A long saw-toothed crimson gash ripped to the right; serrated edges, rose petals flung off as it closes.",
  tags: ["dsrl", "dragon", "slash", "one-shot"], size: [336, 72], density: 2, origin: [168, 36], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0612", "#a01030", "#ff3a58", "#ffb0ba", "#ffffff"], seed: 6 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.95) return;
  const f = ease.outCubic(clamp(k / 0.3)), out = clamp((k - 0.3) / 0.65), L = 78;
  p.each(-82, -16, 82, 16, (x, y, sx, sy) => {
    const u = (x + L) / (2 * L);
    if (u < 0 || u > f) return;
    const saw = 1 - ((u * 22) % 1), w = (6.4 * Math.sin(Math.PI * clamp(u * 0.92 + 0.04)) ** 0.7) * (1 - out) ** 1.3 + 0.2, bow = -5 * Math.sin(u * Math.PI);
    const d = Math.abs(y - bow), e = w * (y < bow ? 1 : 0.62 + 0.75 * saw);
    if (d < e) p.blendPx(sx, sy, d < e * 0.3 ? C[4] : d < e * 0.55 ? C[3] : d < e * 0.86 ? C[2] : C[1], 1);
    else if (d < e + 3) p.blendPx(sx, sy, C[1], (1 - (d - e) / 3) * 0.55 * (1 - out));
  });
  for (let i = 0; i < 18; i++) {
    const u = R.next(), s = clamp((k - u * 0.3) / R.range(0.4, 0.65)), sd = R.next() < 0.5 ? -1 : 1, v = R.range(6, 13), a = R.range(0, 6);
    if (s <= 0 || s >= 1) continue;
    const x = -L + 2 * L * u + 14 * s, y = sd * v * ease.outCubic(s), z = 2.6 * (1 - s), q = a + s * 5;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 3 ? C[2] : C[1]);
  }
}
