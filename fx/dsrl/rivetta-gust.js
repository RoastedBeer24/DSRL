// 리베타: 난기류 돌풍 띠 (1.4초, 왼쪽에서 오른쪽으로 분다 — 반대쪽은 flip). 화면 폭만 한 띠에 바람줄기가 빠르게 흘러가고
// 몇 줄은 끝이 말려 소용돌이를 그린다. 처음엔 옅은 줄 몇 가닥(예고)으로 시작해 점점 많고 진해졌다가 끝에 흩어진다
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";

export const meta = {
  name: "DSRL rivetta gust", desc: "A turbulence gust across a wide band: wind streaks race sideways, some curling into little swirls; a few faint lines first, then many, then they scatter.",
  tags: ["dsrl", "wind", "weather", "one-shot"],
  size: [276, 72], origin: [138, 36], duration: 1.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a2438", "#5a7090", "#a8c4dc", "#e4f2ff", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const env = Math.min(1, k / 0.35) * (k > 0.8 ? (1 - k) / 0.2 : 1);
  for (let i = 0; i < 32; i++) {
    const y0 = R.range(-30, 30), st = R.range(0, 0.7), len = R.range(18, 54), v = R.range(260, 420), curl = R.next() < 0.3;
    const amp = R.range(1, 3), ph = R.range(0, 6);
    const s = t - st * meta.duration * 0.6;
    if (s <= 0) continue;
    const head = -150 + v * s;
    if (head - len > 150) continue;
    const lineA = env * (i < 8 ? 0.9 : 0.65) * clamp(s / 0.1);
    for (let j = 0; j < len; j++) {
      const x = head - j, u = j / len;
      if (x < -138 || x > 137) continue;
      const y = y0 + Math.sin((x + ph * 30) * 0.05) * amp;
      p.blend(Math.round(x), Math.round(y), u < 0.12 ? WHITE : u < 0.45 ? C[3] : C[2], lineA * (1 - u));
    }
    // 말린 끝: 머리 앞에서 작은 원을 그린다
    if (curl && head > -130 && head < 130) {
      const rr = 3.5;
      for (let a = 0; a < Math.PI * 1.6; a += 0.25) {
        const x = head + Math.sin(a) * rr, y = y0 - rr + Math.cos(a) * rr + Math.sin((head + ph * 30) * 0.05) * amp;
        p.blend(Math.round(x), Math.round(y), C[3], lineA * 0.8 * (1 - a / 6));
      }
    }
  }
}
