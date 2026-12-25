// FA-00: 유도 미사일을 쏘아 올릴 때 (발사관 자리). 오른쪽을 본다(게임이 미사일이 나가는 쪽으로 돌린다).
// 앞으로 짧게 찢어지는 하얀 화염, 뒤로 뿜어져 부풀며 옅어지는 배기 연기(위가 밝은 반투명 덩이),
// 앞쪽 부채꼴로 튀는 불티. 0.55초. 색은 팔레트(어두운 → 밝은), 연기는 회색 고정. 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const SMOKE = [0x3a3a44, 0x6a6a78, 0xa8a8b8];

export const meta = {
  name: "DSRL scifi launch", desc: "A missile launch facing right: a short white flame torn forward, exhaust smoke puffing backward and thinning, sparks sprayed in a forward cone.",
  tags: ["dsrl", "scifi", "one-shot"],
  size: [112, 80], density: 2, origin: [48, 40], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a140a", "#8a3a10", "#ff8a2a", "#ffc890", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 배기 연기: 뒤쪽으로 밀려나며 부풀고 옅어진다. 위쪽(빛 받는 쪽)이 밝다
  for (let i = 0; i < 6; i++) {
    const a = Math.PI + R.range(-0.6, 0.6), v = R.range(10, 18), st = R.range(0, 0.12), rr = R.range(2.5, 4);
    const s = Math.min(1, Math.max(0, (k - st) / 0.85));
    if (s <= 0 || s >= 1) continue;
    const d = 2 + v * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d;
    const r = rr * (0.6 + 0.8 * ease.outCubic(s)), al = 0.5 * (1 - s) * Math.min(1, s * 8);
    p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.3 && q > 0.4 ? SMOKE[2] : q < 0.5 ? SMOKE[1] : SMOKE[0]), al);
    if (s < 0.25) p.disc(x, y, r * 0.5, C[2], 0.5 * (1 - s / 0.25));   // 막 나온 연기는 불빛을 머금었다
  }
  // 앞으로 찢어지는 화염
  if (t < 0.12) {
    const f = 1 - t / 0.12, L = 6 + 12 * ease.outCubic(Math.min(1, t / 0.05)), H = 2.5 * f + 0.8;
    p.each(-4, -5, 22, 5, (x, y, sx, sy) => {
      const e = (x < 0 ? -x / 3 : x / L) + Math.abs(y) / H;
      if (e > 1) return;
      p.blendPx(sx, sy, e < 0.4 ? WHITE : e < 0.75 ? C[3] : C[2], f);
    });
    p.disc(0, 0, 2 + 2 * f, WHITE, f);
  }
  // 불티
  for (let i = 0; i < 7; i++) {
    const a = R.range(-0.7, 0.7), v = R.range(14, 24), life = R.range(0.35, 0.6);
    const s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.6 * (1 - s));
  }
}
