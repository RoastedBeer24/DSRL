// 리라의 하트 음표가 맞을 때: 하얀 번쩍임에서 하트 모양 빛 테가 부풀어 퍼지고, 작은 하트 다섯이 튀어 올랐다 흩어지며,
// 네 갈래 반짝이가 한 번 켜졌다 꺼진다. 0.4초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { heartSdf } from "../pickups/_lib.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra heart pop", desc: "A heart note lands: a white flash, a heart-shaped ring of light swells outward and thins, five tiny hearts pop up and scatter, a four-ray sparkle winks once.",
  tags: ["dsrl", "impact", "one-shot", "music"],
  size: [80, 80], density: 2, origin: [40, 40], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#a8206a", "#ff4a9a", "#ffaad2", "#8af0ff"], seed: 5 },
};

const MINI = [[-1, -1], [1, -1], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [-1, 1], [0, 1], [1, 1], [0, 2]];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 번쩍임
  if (k < 0.16) { const q = k / 0.16; p.disc(0, 0, 4.5 * (1 - q) + 1, WHITE, 1); p.disc(0, 0, 6.5 * (1 - q) + 1, C[2], 0.5 * (1 - q)); }
  // 하트 모양 빛 테
  const s = ease.outCubic(clamp(k / 0.8)), W = 3 + 10 * s, th = 1.3 * (1 - s) + 0.5, fade = 1 - ease.inQuad(clamp(k / 0.85));
  const Wi = W - (1.6 * (1 - s) + 1.0);
  p.each(-16, -16, 16, 16, (x, y, px, py) => {
    if (heartSdf(x + 0.5, y + 0.5, 0, 0.5, W, W * 0.9) > 0 || heartSdf(x + 0.5, y + 0.5, 0, 0.5, Wi, Wi * 0.9) <= 0) return;
    p.blendPx(px, py, k < 0.3 ? WHITE : (k < 0.45 ? C[2] : C[1]), fade);
  });
  // 작은 하트 다섯
  for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + (i - 2) * 0.75 + R.range(-0.2, 0.2), v = R.range(13, 19), life = R.range(0.7, 0.95);
    const q = clamp(k / life); if (q >= 1) continue;
    const d = 3 + v * ease.outQuart(q), x = Math.round(Math.cos(a) * d), y = Math.round(Math.sin(a) * d + 8 * q * q);
    const c = q < 0.2 ? WHITE : (i % 2 ? C[2] : C[1]);
    for (const [mx, my] of MINI) p.blend(x + mx, y + my, c, 1 - q * q);
  }
  // 네 갈래 반짝이
  const g = Math.sin(clamp((k - 0.08) / 0.45) * Math.PI);
  if (g > 0.05) { const L = 2 + 5 * g; for (let d = 1; d < L; d += 0.5) { const a = g * (1 - d / L); p.blend(d + 5, -5, C[3], a); p.blend(-d + 5, -5, C[3], a); p.blend(5, -5 + d, C[3], a); p.blend(5, -5 - d, C[3], a); } p.blend(5, -5, WHITE, g); }
}
