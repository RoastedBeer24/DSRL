// 가라앉은 신전: 수문 물보라 (게 수인의 수문이 닫히는 순간, 문 안쪽 가장자리). 오른쪽을 본다(게임이 돌린다).
// 문 가장자리를 따라 세로로 긴 물마루가 앞으로 말려 나와 하얀 거품을 뿌리고, 물방울이 앞으로 튀었다 가라앉는다.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL temple wave", desc: "Floodgate spray facing right: a tall foam crest curls forward off the gate edge, throws white spray and droplets that arc out and settle.",
  tags: ["dsrl", "water", "wave", "one-shot"],
  size: [96, 144], density: 2, origin: [16, 72], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#062030", "#0a6a8a", "#3ad0f0", "#a8f4ff", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), ph = R.range(0, 6);
  const push = ease.outCubic(clamp(t / 0.25)), fade = 1 - ease.inQuad(clamp((k - 0.3) / 0.65));
  // 물마루: 위아래로 길고 가운데가 앞으로 불룩한 물살. 앞 가장자리는 하얀 거품 선, 뒤는 옅은 물빛
  p.each(-4, -32, 32, 32, (x, y, sx, sy) => {
    const v = y / 30;                                     // -1 .. 1
    if (Math.abs(v) > 1) return;
    const front = (1 - v * v) * (3 + 13 * push) + 1.2 * Math.sin(y * 0.9 + ph + t * 20) + 0.8 * Math.sin(y * 1.7 - t * 13);
    const back = front - 4 - 5 * push;
    if (x > front + 0.5 || x < back) return;
    const q = (x - back) / (front - back + 0.01);         // 0 뒤 → 1 앞
    const edge = 1 - Math.abs(v) * 0.6;
    if (q > 0.84) p.blendPx(sx, sy, Math.sin(y * 0.7 + ph) > -0.2 ? WHITE : C[3], fade * 0.95 * edge);
    else if (q > 0.62) p.blendPx(sx, sy, C[3], fade * 0.55 * edge);
    else p.blendPx(sx, sy, C[2], fade * 0.3 * q * edge);
  });
  // 물마루 앞의 빛
  for (let y = -24; y <= 24; y += 6) p.light((1 - (y / 30) ** 2) * (3 + 13 * push), y, C[3], 0.25 * fade);
  // 거품 물방울: 마루 앞에서 튀어 나가 감속하며 작아진다
  for (let i = 0; i < 14; i++) {
    const y0 = R.range(-26, 26), v = R.range(10, 22), st = R.range(0.05, 0.25), life = R.range(0.35, 0.6), ang = R.range(-0.5, 0.5);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const base = (1 - (y0 / 30) ** 2) * 16, d = v * ease.outQuart(s);
    const x = base + Math.cos(ang) * d, y = y0 + Math.sin(ang) * d;
    p.blend(x, y, s < 0.4 ? WHITE : C[3], 1 - s);
    p.blend(x - Math.cos(ang), y - Math.sin(ang), C[2], 0.6 * (1 - s));
    p.light(x, y, C[3], 0.15 * (1 - s));
  }
}
