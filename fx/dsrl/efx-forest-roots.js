// 세계수의 숲: 뿌리가 땅을 뚫고 솟는다. 흙덩이가 튀고, 굽은 뿌리 세 가닥이 채찍처럼 솟아 끝이 말리며,
// 잎사귀 몇 장이 흩날린다. 위를 본다(땅이 아래). 실바 '사계' 바닥의 뿌리, 덩굴 벽이 돋을 때, 니힐 차원. 0.9초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL forest roots", desc: "Roots burst from the ground facing up: soil clods fly, three curved roots whip upward and curl at the tips, a few leaves flutter off.",
  tags: ["dsrl", "forest", "nature", "one-shot"],
  size: [128, 144], density: 2, origin: [64, 120], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c1a0e", "#357530", "#6fc46a", "#c8f0a0", "#ffffff"], seed: 6 },
};

const BARK = hex("#6a4a2a"), BARK2 = hex("#3a2614"), BARKL = hex("#9a7a4a"), SOIL = hex("#4a3420");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const grow = ease.outBack(clamp(k / 0.3)), fade = 1 - ease.inQuad(clamp((k - 0.55) / 0.42));
  if (t < 0.07) { p.disc(0, -2, 6, C[3], 0.7); p.glow(0, -4, 16, C[2], 0.5); }
  // 뿌리 세 가닥: 아래가 굵고 끝이 말린다
  for (let i = 0; i < 3; i++) {
    const bx = (i - 1) * 7, lean = (i - 1) * 1.3, H = (i === 1 ? 32 : 22) * grow, curl = (i === 1 ? 0.8 : -(i - 1)) * 1.2;
    let x = bx, y = 0, a = -Math.PI / 2 + lean * 0.4;
    for (let j = 0; j <= H; j += 0.5) {
      const q = j / Math.max(H, 1), w = 2.6 * (1 - q * 0.8);
      a += (curl * q * q * 0.12) + lean * 0.004;
      x += Math.cos(a) * 0.5; y += Math.sin(a) * 0.5;
      const nx = -Math.sin(a), ny = Math.cos(a);
      for (let v = -w; v <= w; v += 0.5) p.blend(x + nx * v, y + ny * v, Math.abs(v) > w - 0.6 ? BARK2 : v < 0 ? BARKL : BARK, fade);
      if (q > 0.97) p.blend(x, y, C[3], fade);
    }
    p.light(x, y, C[2], 0.3 * fade);
  }
  // 흙덩이
  for (let i = 0; i < 8; i++) {
    const a = -Math.PI / 2 + R.range(-1.2, 1.2), sp = R.range(50, 90), tt = t;
    const x = Math.cos(a) * sp * tt, y = Math.sin(a) * sp * tt + 0.5 * 300 * tt * tt;
    if (y > 2) continue;
    p.disc(x, y, R.range(0.8, 1.5), SOIL, fade);
  }
  // 잎사귀: 흩날리며 흔들린다
  for (let i = 0; i < 5; i++) {
    const st = R.range(0.05, 0.3), u = clamp((k - st) / 0.6);
    if (u <= 0 || u >= 1) continue;
    const x = R.range(-14, 14) + Math.sin(u * 6 + i) * 4, y = -R.range(14, 28) + 10 * u;
    p.blend(x, y, C[3], 1 - u); p.blend(x + 1, y, C[2], 1 - u); p.blend(x + 1, y + 1, C[1], 1 - u);
  }
}
