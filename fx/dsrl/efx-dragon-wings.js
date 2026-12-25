// 용암 용의 둥지 중간보스 불사조 수인: 불꽃 날개가 활짝 펼쳐진다. 양옆으로 깃 모양 불길 다섯 가닥씩이
// 접혔다가 부채처럼 펴지고(위로 휘어), 끝에서 깃털 불티가 흩날리며 사그라든다. 깃털을 쏘기 직전, 재생의 고리. 0.7초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dragon wings", desc: "Phoenix wings of flame spread open: five feather-shaped flame tongues per side unfold like a fan and curl up, then shed burning feather sparks and die down.",
  tags: ["dsrl", "dragon", "fire", "one-shot"],
  size: [224, 144], density: 2, origin: [112, 80], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0a08", "#c83010", "#ff8a40", "#ffd25a", "#fff6c0"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const open = ease.outBack(clamp(k / 0.3)), fade = 1 - ease.inQuad(clamp((k - 0.45) / 0.5));
  if (t < 0.08) { p.disc(0, 0, 5, WHITE, 0.9 * (1 - t / 0.08)); p.glow(0, 0, 20, C[3], 0.7); }
  for (const s of [-1, 1]) {
    for (let i = 0; i < 5; i++) {
      // 깃의 방향: 접힌 아래쪽(-) → 펼친 옆·위쪽
      const a0 = Math.PI / 2 + s * 0.3, a1 = (s > 0 ? 0 : Math.PI) - s * (0.75 - i * 0.28);
      const a = a0 + (a1 - a0) * open, L = (22 + (i === 1 ? 8 : i === 2 ? 6 : 0) - i * 2) * (0.6 + 0.4 * open);
      const ca = Math.cos(a), sa = Math.sin(a), nx = -sa, ny = ca;
      for (let j = 3; j <= L; j += 0.5) {
        const q = j / L, w = 2.8 * Math.sin(Math.PI * Math.min(1, q * 1.05)) * (1 - q * 0.3);
        const curl = -s * 3 * q * q;                                   // 끝이 위로 휜다
        for (let v = -w; v <= w; v += 0.5) {
          const e = Math.abs(v) / Math.max(w, 0.3), heat = (1 - q * 0.8) * (1 - e * 0.7);
          const c = heat > 0.66 ? C[4] : heat > 0.45 ? C[3] : heat > 0.22 ? C[2] : C[1];
          p.blend(ca * j + nx * (v + curl * s), sa * j + ny * (v + curl * s) - 2 * q * q * 4, c, (heat > 0.22 ? 0.85 : 0.55) * fade);
        }
      }
      p.light(ca * L * 0.6, sa * L * 0.6, C[2], 0.3 * fade);
    }
  }
  p.glow(0, 0, 16, C[3], 0.4 * fade);
  // 깃털 불티: 날개 끝에서 흩날린다
  for (let i = 0; i < 10; i++) {
    const s = i % 2 ? 1 : -1, st = R.range(0.25, 0.5), u = clamp((k - st) / 0.45);
    if (u <= 0 || u >= 1) continue;
    const x = s * (R.range(14, 28) + 10 * u), y = -R.range(0, 14) + 10 * u * u + Math.sin(u * 8 + i) * 2;
    p.blend(x, y, u < 0.3 ? WHITE : C[3], 1 - u);
    p.blend(x - s, y - 1, C[2], 0.6 * (1 - u));
    p.light(x, y, C[2], 0.25 * (1 - u));
  }
}
