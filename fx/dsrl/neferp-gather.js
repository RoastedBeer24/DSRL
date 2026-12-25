// 네페르 순간이동(나타남): 사방에서 빛가루가 한 점으로 모여들고 위에서 가는 햇살 기둥이 내리꽂힌 뒤,
// 하얗게 번쩍이며 빛살 여덟과 금빛 테(반지름 약 28, 나타나는 섬광의 피해 범위)가 퍼진다. 0.4초. 중심은 기체 판정점.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer sun gather", desc: "Light motes rush to a point while a thin sunbeam drops from above, then a white flash with eight rays and a gold ring spreading to radius ~28.",
  tags: ["dsrl", "teleport", "sun", "one-shot"],
  size: [128, 160], density: 2, origin: [64, 96], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#b0600c", "#ffc030", "#fff0a0", "#5ae8d8"], seed: 33 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, R = new Rng(o.seed), POP = 0.3;
  if (k >= 0.98) return;
  if (k < POP) {
    const u = k / POP;
    for (let i = 0; i < 22; i++) {
      const a = i * TAU / 22 + R.range(-0.2, 0.2), d0 = R.range(18, 30), d = d0 * (1 - ease.inQuad(u));
      p.blend(Math.cos(a) * d, Math.sin(a) * d, WHITE, 0.9);
      p.blend(Math.cos(a) * (d + 1.5), Math.sin(a) * (d + 1.5), i % 4 ? C[2] : C[3], 0.6);
    }
    // 햇살 기둥이 위에서 내려온다
    const bot = -46 + 46 * ease.inCubic(u);
    for (let y = -46; y <= bot; y++) { p.blend(0, y, y > bot - 3 ? WHITE : C[2], 0.8); p.blend(-1, y, C[1], 0.35); p.blend(1, y, C[1], 0.35); }
    p.disc(0, 0, 1 + 2 * u, WHITE, u);
    return;
  }
  const s = (k - POP) / (1 - POP);
  if (s < 0.25) p.disc(0, 0, 7 * (1 - s * 2), WHITE, 1 - s * 3);
  // 빛살
  const L = 18 * ease.outCubic(clamp(s / 0.35)) * (1 - ease.inQuad(clamp((s - 0.3) / 0.7)));
  for (let i = 0; i < 8; i++) {
    const a = i * TAU / 8 - Math.PI / 2, big = i % 2 === 0, LL = L * (big ? 1 : 0.6);
    for (let d = 3; d <= 3 + LL; d += 0.5) {
      const q = (d - 3) / Math.max(LL, 0.1);
      p.blend(Math.cos(a) * d, Math.sin(a) * d, q < 0.3 ? WHITE : q < 0.7 ? C[2] : C[1], 1 - q);
    }
  }
  // 금빛 테 (피해 범위)
  const rr = 6 + 22 * ease.outCubic(s);
  p.ring(0, 0, rr, 1.5, s < 0.2 ? WHITE : C[1], 0.9 * (1 - s));
  p.ring(0, 0, rr * 0.8, 1.3, C[3], 0.4 * (1 - s));
  // 흩날리는 불티
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, TAU), v = R.range(10, 26), d = v * ease.outQuad(s);
    p.blend(Math.cos(a) * d, Math.sin(a) * d - 4 * s, i % 2 ? C[2] : C[1], 1 - s);
  }
}
