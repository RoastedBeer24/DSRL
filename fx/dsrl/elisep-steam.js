// 엘리제(플레이어) 증기 한 줌: 대시 길·태엽 팔 배기구에 남는 작은 김. 첫 순간 흰 분사, 덩이 다섯이 부풀며 위로 조금 뜨고
// 위가 밝게 빛을 받으며 옅어진다. 진짜 알파(망점 없음). 0.6초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL elisep steam", desc: "A small steam puff: a white hiss, five lumps swelling and drifting up, lit on top, thinning away.",
  tags: ["dsrl", "steam", "smoke", "one-shot"],
  size: [64, 60], density: 2, origin: [32, 34], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a3632", "#8a847a", "#cfc8ba", "#f6f2ea", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.06) p.disc(0, 0, 3 + 2 * (1 - t / 0.06), WHITE, 0.8);
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * Math.PI * 2 + R.range(-0.4, 0.4), v = R.range(2, 9), st = R.range(0, 0.08), life = R.range(0.4, 0.55);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 1 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.7 - 5 * s;
    const r = R.range(2, 3.2) + 3.5 * ease.outCubic(s), al = (1 - ease.inQuad(s)) * 0.42;
    p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.3 && q > 0.35 ? C[3] : q > 0.75 ? C[1] : C[2]), (q) => al * (1 - q * q));
    if (s < 0.35) p.disc(x - 0.5, y - 1, r * 0.45, WHITE, al * (1 - s / 0.35));
  }
}
