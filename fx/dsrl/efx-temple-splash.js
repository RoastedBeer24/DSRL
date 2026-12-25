// 가라앉은 신전: 물보라 (큰 거품이 터질 때, 거품 감옥의 거품이 깨질 때). 위에서 내려다본 물방울 왕관:
// 하얀 물결 한 프레임 → 들쭉날쭉한 거품 테가 퍼지며 끊어지고, 물방울이 꼬리를 끌며 튀어 나가 감속하며 사라진다.
// 둥근 알갱이가 탄처럼 보이지 않게 물방울은 1~2px 에 꼬리를 달고 짧게 산다. 색은 팔레트(어두운 → 밝은), 무작위는 시드로만.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 고리: 반지름 r(각도마다 달라도 된다), 굵기 w 의 띠를 진짜 알파로. keep(ang) 이 false 면 그 각도는 비운다
const sring = (p, r, w, c, a, keep) => {
  const R = typeof r === "function" ? 24 : r;
  p.each(-R - w - 3, -R - w - 3, R + w + 3, R + w + 3, (x, y, sx, sy) => {
    const ang = Math.atan2(y, x), rr = typeof r === "function" ? r(ang) : r;
    const d = Math.abs(Math.hypot(x, y) - rr);
    if (d < w && (!keep || keep(ang))) p.blendPx(sx, sy, typeof c === "function" ? c(ang) : c, a * (1 - d / w));
  });
};

export const meta = {
  name: "DSRL temple splash", desc: "Top-down water burst: a white slap, a scalloped foam crown that spreads and tears apart, droplets with tails flung out and braking.",
  tags: ["dsrl", "water", "splash", "one-shot"],
  size: [104, 104], density: 2, origin: [52, 52], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#062030", "#0a6a8a", "#3ad0f0", "#a8f4ff", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed), ph = R.range(0, 6.28);
  // 물을 때린 순간: 납작한 하얀 물결과 옅은 물빛
  if (t < 0.08) {
    const f = 1 - t / 0.08;
    p.disc(0, 0, 3.5 + 2.5 * f, WHITE, 0.95);
    p.disc(0, 0, 6 + 3 * f, C[3], 0.5 * f);
    p.glow(0, 0, 14, C[3], 0.7 * f);
  }
  // 거품 테: 들쭉날쭉하게 퍼지다 군데군데 끊어진다
  const u = clamp(t / 0.42);
  if (u < 1) {
    const rr = 3 + 15 * ease.outExpo(u);
    const lobe = (a) => rr * (1 + 0.04 * Math.sin(a * 9 + ph) + 0.03 * Math.sin(a * 13 - ph * 2));
    const tear = (a) => Math.sin(a * 9 + ph * 3) + 0.5 * Math.sin(a * 4 - ph) > -1.5 + u * 2.4;      // 점점 끊어져 물보라 조각이 된다
    sring(p, lobe, u < 0.25 ? 1.8 : 1.3, (a) => (Math.sin(a + 2.4) > 0.3 ? WHITE : C[3]), Math.min(1, 1.25 - u * 1.2), tear);
    // 안쪽의 옅은 물빛 원판 (물결이 지나간 자리)
  }
  // 둘째 잔물결: 조금 늦게, 얇게
  const u2 = clamp((t - 0.12) / 0.38);
  if (u2 > 0 && u2 < 1) sring(p, 2 + 9 * ease.outCubic(u2), 1.0, C[3], 0.55 * (1 - u2));
  // 물방울: 꼬리를 끌며 튀어 나가 감속, 끝에서 작아진다
  for (let i = 0; i < 11; i++) {
    const a = (i / 11) * Math.PI * 2 + R.range(-0.25, 0.25), v = R.range(14, 22), life = R.range(0.5, 0.9), st = R.range(0, 0.08);
    const s = clamp((k - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), tail = 4 * (1 - s) + 1;
    const cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= tail; j++) {
      const q = j / (tail + 1);
      p.blend(cx * (d - j), cy * (d - j), j === 0 ? (s < 0.5 ? WHITE : C[3]) : q < 0.5 ? C[3] : C[2], (1 - s * 0.8) * (1 - q));
    }
    p.light(cx * d, cy * d, C[3], 0.18 * (1 - s));
  }
}
