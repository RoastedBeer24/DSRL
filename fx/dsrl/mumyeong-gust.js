// 무명객 대시 '순풍 도약': 뛰어오르는 자리에 이는 돌풍(한 번, 0.42초, 위에서 본 모습).
// 소용돌이 바람 띠 셋이 감기며 바깥으로 퍼지고(머리는 희고 꼬리로 갈수록 옥빛으로 가늘어진다), 가운데 섬광과 얇은 고리,
// 흰 깃 몇 장이 휘돌며 날린다. 같은 그림을 키워 버스트 끝의 큰 돌풍(mumyeong-gale)으로도 쓴다. 망점 없이 진짜 알파.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { feather } from "./mumyeong-foresee.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mumyeong gust", desc: "A gust kicked up by a leap, seen from above: three spiral wind bands unwind outward (white heads, jade tapering tails), a center flash, a thin ring and a few white feathers whirling away.",
  tags: ["dsrl", "wind", "one-shot"],
  size: [168, 168], density: 2, origin: [84, 84], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 11 },
};

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

/** 소용돌이 돌풍. S 크기 배율, arcs 바람 띠 수, nf 깃 수 */
export function swirl(p, u, C, seed, S, arcs, nf) {
  const R = new Rng(seed);
  if (u >= 0.97) return;
  // 가운데 섬광
  if (u < 0.22) { const f = 1 - u / 0.22; p.disc(0, 0, (4 + 7 * f) * S, C[3], 0.4 * f); p.disc(0, 0, (2 + 4 * f) * S, WHITE, 0.85 * f); }
  // 얇은 고리
  const kr = clamp(u / 0.8);
  sring(p, (5 + 31 * ease.outCubic(kr)) * S, 1.2 + 0.5 * S, C[2], 0.45 * (1 - kr));
  sring(p, (5 + 31 * ease.outCubic(kr)) * S, 0.7, C[4], 0.8 * (1 - kr));
  // 바람 띠: 감기며 퍼진다. 띠마다 반지름·길이·굵기가 다르다
  for (let i = 0; i < arcs; i++) {
    const a0 = (i / arcs) * Math.PI * 2 + R.range(-0.3, 0.3), r0 = R.range(4, 9) * S, r1 = R.range(24, 34) * S, wid = R.range(1.6, 2.6) * (0.7 + 0.3 * S), len = R.range(1.5, 2.3), dl = R.range(0, 0.12);
    const k = clamp((u - dl) / (0.95 - dl));
    if (k <= 0 || k >= 1) continue;
    const e = ease.outCubic(k), head = a0 + 4.2 * e, fa = 1 - ease.inQuad(k);
    const n = Math.ceil(len * r1);
    for (let j = 0; j <= n; j++) {
      const q = j / n;                                       // 0 머리 → 1 꼬리
      const ang = head - q * len * (0.35 + 0.65 * e), rr = r0 + (r1 - r0) * e * (1 - 0.28 * q);
      const w = wid * (1 - q) ** 0.8 * Math.min(1, 0.15 + q * 7);   // 머리는 뾰족하게, 꼬리로 가늘게
      for (let v = -w; v <= w; v += 0.5) {
        const m = Math.abs(v) / Math.max(w, 0.3);
        p.blend(Math.cos(ang) * (rr + v), Math.sin(ang) * (rr + v), q < 0.12 && m < 0.6 ? WHITE : m < 0.45 ? C[4] : q < 0.5 ? C[3] : C[2], fa * (1 - q * 0.75) * (1 - m * 0.5));
      }
    }
  }
  // 깃: 바람을 타고 돌며 날린다
  for (let i = 0; i < nf; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(16, 30) * S, life = R.range(0.7, 1), st = R.range(0, 0.1);
    const s = clamp((u - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 5 * S + sp * ease.outQuart(s), ang = a + 1.6 * ease.outCubic(s);
    feather(p, Math.cos(ang) * d, Math.sin(ang) * d, ang + 1.2 + Math.sin(s * 9 + i) * 0.9, R.range(2.4, 3.4), C, 1 - ease.inQuad(s));
  }
}

export function draw(p, t, o) {
  p = hd(p);
  swirl(p, t / meta.duration, fit(o.palette, 5), o.seed, 1, 3, 4);
}
