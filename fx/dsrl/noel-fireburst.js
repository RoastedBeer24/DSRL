// 노엘의 불꽃 물약이 터질 때: 깨진 자리에서 주황 불덩이가 확 부풀고, 불꽃 혀가 사방으로 튀며 위로 솟고,
// 불티가 떠오르고 검붉은 연기가 피어 흩어진다. 마녀의 불답게 불꽃 끝에 분홍·보랏빛이 살짝 돈다. 0.7초.
import { fit, ease, Rng, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL noel fire potion", desc: "A fire potion bursts: an orange fireball swells, flame tongues fling out and rise, embers float up, dark red smoke puffs and drifts; flame tips tinged pink.",
  tags: ["dsrl", "fire", "explosion", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 80], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a10", "#a02a1a", "#ff6a2a", "#ffb84a", "#fff0a0", "#ff6ab8"], seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 연기
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, 6.28), st = R.range(0.15, 0.3), u = clamp((k - st) / 0.65);
    if (u <= 0 || u >= 1) continue;
    const x = Math.cos(a) * (5 + 8 * u), y = Math.sin(a) * 5 - 16 * ease.outCubic(u);
    p.disc(x, y, 2.5 + 3.5 * u, C[0], 0.65 * (1 - u)); p.disc(x - 1, y - 1.2, 1.5 + 2 * u, C[1], 0.3 * (1 - u));
  }
  // 불덩이
  const s = clamp(k / 0.35), r = 3 + 11 * ease.outExpo(s);
  if (s < 1) {
    p.disc(0, 0, r + 1.5, C[1], 0.8 * (1 - s));
    p.disc(0, -1, r, C[2], 1 - s);
    p.disc(0, -2, r * 0.66, C[3], 1 - s);
    p.disc(0, -2.5, r * 0.36, s < 0.4 ? WHITE : C[4], 1 - s);
  }
  // 불꽃 혀
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * 6.28 + R.range(-0.25, 0.25), v = R.range(14, 24), life = R.range(0.4, 0.7);
    const u = clamp(k / life); if (u >= 1) continue;
    const d = 3 + v * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d - 10 * u;
    for (let j = 0; j < 4; j++) p.disc(x - Math.cos(a) * j * 1.3, y - Math.sin(a) * j * 1.3 + j * 0.8 * u, (1.8 - j * 0.35) * (1 - u * 0.5), j === 0 ? (u < 0.3 ? C[4] : C[3]) : j < 2 ? C[2] : C[5], (1 - u) * (1 - j * 0.2));
  }
  // 불티
  for (let i = 0; i < 10; i++) {
    const x0 = R.range(-10, 10), st = R.range(0.1, 0.4), u = clamp((k - st) / 0.5);
    if (u <= 0 || u >= 1) continue;
    p.blend(x0 + Math.sin(u * 8 + i) * 2, -4 - 22 * ease.outCubic(u), u < 0.4 ? C[4] : C[3], 1 - u);
  }
}
