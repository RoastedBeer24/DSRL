// 네페르 태양 구슬 명중: 흰 섬광이 번쩍 → 금빛 빛살 여섯이 뻗었다 짧아지고, 주황 테가 퍼지며 사라진다. 불티 몇 점. 0.3초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer sun pop", desc: "A white flash, six gold rays shoot and retract, an orange ring spreads and fades, a few embers.",
  tags: ["dsrl", "impact", "sun", "one-shot"],
  size: [56, 56], density: 2, origin: [28, 28], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#c0480c", "#ffb02a", "#fff0a0"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 3), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.97) return;
  if (k < 0.25) p.disc(0, 0, 3.5 - k * 6, WHITE, 1 - k * 3);
  const L = 9 * ease.outCubic(clamp(k / 0.4)) * (1 - ease.inQuad(clamp((k - 0.4) / 0.6)));
  for (let i = 0; i < 6; i++) {
    const a = i * TAU / 6 + 0.3;
    for (let d = 1.5; d <= 1.5 + L; d += 0.5) {
      const q = (d - 1.5) / Math.max(L, 0.1);
      const c = q < 0.3 ? WHITE : q < 0.7 ? C[2] : C[1], al = (1 - q * 0.7) * (1 - k * 0.5);
      p.blend(Math.cos(a) * d, Math.sin(a) * d, c, al); p.blend(Math.cos(a) * d - Math.sin(a) * 0.6, Math.sin(a) * d + Math.cos(a) * 0.6, c, al * 0.5);
    }
  }
  const rr = 2 + 9 * ease.outCubic(k);
  p.ring(0, 0, rr, 1.6 * (1 - k) + 0.6, k < 0.3 ? C[2] : C[1], 0.9 * (1 - k * k));
  for (let i = 0; i < 6; i++) {
    const a = R.range(0, TAU), v = R.range(6, 12), d = v * ease.outQuad(k);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 4 * k * k, i % 2 ? C[1] : C[2], 1 - k);
  }
}
