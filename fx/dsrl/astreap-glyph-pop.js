// 아스트레아 별 글자 명중(한 번): 흰 십자 섬광이 번쩍하고 네 갈래 빛살이 뻗었다 잦아들며,
// 보랏빛 작은 글자 점들이 둥글게 흩어진다. 0.27초.
import { fit, ease, WHITE, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea glyph pop", desc: "A white cross flash with four rays that stretch and fade, and tiny violet glyph dots scattering in a ring.",
  tags: ["dsrl", "library", "star", "impact", "one-shot"],
  size: [56, 56], density: 2, origin: [28, 28], duration: 0.27, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a3090", "#8a6ae0", "#c8b8ff", "#ffd060", "#fff0b0"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.97) return;
  const f = 1 - k;
  // 섬광 원
  const fr = 3 * (1 - k);
  p.each(-4, -4, 4, 4, (x, y, sx, sy) => {
    const d = Math.hypot(x + 0.5, y + 0.5);
    if (d < fr) p.blendPx(sx, sy, d < fr * 0.5 ? WHITE : C[4], f);
  });
  // 네 갈래 빛살
  const L = 3 + 8 * ease.outCubic(clamp(k / 0.5));
  for (let i = 1; i <= L; i++) {
    const a = f * (1 - i / (L + 1));
    const c = i < L * 0.4 ? WHITE : C[3];
    p.blend(0, -i, c, a); p.blend(0, i, c, a); p.blend(-i * 0.7, 0, c, a); p.blend(i * 0.7, 0, c, a);
  }
  // 흩어지는 글자 점
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4 + R.range(-0.2, 0.2), d = 3 + 8 * ease.outQuad(k) * R.range(0.8, 1.2);
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, i % 2 ? C[2] : C[1], f);
    if (i % 3 === 0) p.blend(x + 1, y, C[1], f * 0.6);
  }
}
