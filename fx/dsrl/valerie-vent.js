// 발레리: 갈라진 바닥에서 고압 증기가 솟는다. 흰 심지 기둥이 확 올라왔다가 구름으로 부풀어 흩어진다. 위를 본다. 0.55초.
import { fit, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL valerie vent", desc: "High-pressure steam bursts up from a cracked floor: a white jet shoots up, then billows into clouds and thins out.",
  tags: ["dsrl", "clockwork", "steam", "one-shot"],
  size: [128, 144], density: 2, origin: [64, 108], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a2018", "#d8783a", "#ffc88a", "#ffeed0", "#ffffff"], seed: 9 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  p.glow(0, 0, 14, C[1], 0.7 * (1 - k));
  for (let i = 0; i < 16; i++) {
    const st = R.range(0, 0.25), u = clamp((k - st) / (1 - st)), sx = R.range(-1, 1);
    if (u <= 0) continue;
    const e = 1 - (1 - u) * (1 - u), y = -e * R.range(16, 44), x = sx * (2 + 15 * e), r = R.range(2, 4) + 5 * u;
    const a = 0.8 * (1 - u);
    p.disc(x, y, r, C[2], a * 0.55);
    p.disc(x - 0.6, y - 0.8, r * 0.7, C[3], a * 0.8);
    if (u < 0.45) p.disc(x, y, r * 0.38, C[4], a);
  }
  const j = clamp(1 - k / 0.4);
  if (j > 0) for (let y = 0; y < 34 * clamp(k / 0.1); y++) {
    const w = (2.6 - y * 0.05) * j;
    for (let x = -w; x <= w; x += 0.5) p.blend(x, -y, Math.abs(x) < w * 0.5 ? WHITE : C[3], 0.95 * j);
  }
}
