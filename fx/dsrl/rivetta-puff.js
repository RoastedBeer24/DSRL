// 리베타: 비행운 증기 덩이 (0.9초). 복엽기 배기관과 날개 끝에서 줄줄이 남기는 흰 김. 처음엔 작고 진한 흰 덩이가
// 뭉게뭉게 부풀며(작은 원판 넷이 서로 다른 빠르기로) 위쪽은 밝고 아래쪽은 푸르스름한 그늘이 지고, 끝으로 갈수록 옅게 흩어진다. 망점 없이 진짜 알파
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rivetta contrail puff", desc: "A contrail puff: a small dense white blob that billows into four soft lobes, lit on top with a cool shade below, thinning away.",
  tags: ["dsrl", "steam", "smoke", "one-shot"],
  size: [56, 56], density: 2, origin: [28, 28], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a4458", "#8a96ac", "#d4dcea", "#f4f8ff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  for (let i = 0; i < 4; i++) {
    const a = R.range(0, Math.PI * 2), v = R.range(2, 6), r0 = R.range(1.6, 2.6), g = R.range(3.5, 6.5), st = R.range(0, 0.08);
    const s = clamp((t - st) / (meta.duration - st));
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d - 1.5 * s;
    const r = r0 + g * ease.outQuart(s), al = (1 - ease.inQuad(s)) * (0.5 - 0.15 * s);
    // 위는 빛을 받아 희고, 아래 가장자리에 푸른 그늘
    p.disc(x, y, r, (q, ang) => (Math.sin(ang) > 0.35 && q > 0.55 ? C[1] : q < 0.5 ? C[3] : C[2]), (q) => al * (1 - q * q * q));
  }
  // 갓 뿜어진 순간의 흰 심지
  if (k < 0.25) p.disc(0, 0, 2.2 + 3 * k, WHITE, 0.8 * (1 - k / 0.25));
}
