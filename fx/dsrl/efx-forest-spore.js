// 세계수의 숲: 포자가 터진다. 퐁 하고 작은 섬광, 둥근 포자 구름이 부풀며 옅어지고, 빛나는 포자 알갱이가
// 천천히 떠올라 흔들리다 사라진다. 실바 '포자와 덩굴'의 포자, 버섯 지휘자의 박자·버섯. 0.9초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL forest spore", desc: "A spore pop: a small flash, a round spore cloud swelling and thinning, glowing motes drifting up and swaying out.",
  tags: ["dsrl", "forest", "nature", "one-shot"],
  size: [96, 112], density: 2, origin: [48, 64], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a04", "#8a6a1a", "#e8c050", "#fff0a8", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) { const f = 1 - t / 0.07; p.disc(0, 0, 4 + 2 * f, WHITE, 0.85); p.glow(0, 0, 14, C[3], 0.6 * f); }
  // 포자 구름: 작은 뭉치 다섯이 부푼다
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.4, 0.4), dist = R.range(3, 8), r0 = R.range(3.5, 5), life = R.range(0.6, 0.85);
    const u = clamp(k / life);
    if (u >= 1) continue;
    const d = dist * ease.outQuart(u), x = Math.cos(a) * d, y = Math.sin(a) * d - 4 * u;
    const r = r0 * (0.6 + 0.8 * ease.outCubic(u)), f = 1 - ease.inQuad(u);
    p.disc(x, y, r, (dd, an) => (Math.sin(an) < -0.3 && dd > 0.4 ? C[3] : C[2]), (dd) => (0.5 - 0.25 * dd) * f);
  }
  // 포자 알갱이: 떠올라 흔들린다
  for (let i = 0; i < 10; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(6, 14), st = R.range(0, 0.15), u = clamp((k - st) / 0.85);
    if (u <= 0 || u >= 1) continue;
    const x = Math.cos(a) * sp * ease.outCubic(u) + Math.sin(u * 7 + i) * 1.5, y = Math.sin(a) * sp * ease.outCubic(u) - 12 * u;
    const tw = 0.6 + 0.4 * Math.sin(u * 20 + i);
    p.blend(x, y, u < 0.3 ? WHITE : C[3], (1 - u) * tw);
    p.light(x, y, C[2], 0.3 * (1 - u));
  }
}
