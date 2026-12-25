// 보스 패턴 공용: 빛이 모인다 (표식이 맺힐 때, 탄을 모아 쏘기 전). 여덟 갈래 빛점이 바깥에서 가운데로 빨려 들고,
// 가운데 심지가 커지며 바깥 고리가 오그라든다. 마지막에 한 프레임 하얗게 번쩍이고 사라진다(탄이 그 자리에서 나간다).
// 게임이 재생 속도를 맞춰 모으는 시간과 끝이 같게 한다(sp). 색은 팔레트(어두운 → 밝은), 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 고리: 반지름 r, 굵기 w 의 띠를 진짜 알파로 (망점 없이)
const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL efx gather", desc: "Energy gathering in: eight dotted streaks drawn into a growing white-hot core, a ring tightening, a one-frame flash at the end.",
  tags: ["dsrl", "charge", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#8a1f3a", "#ff4a5a", "#ffa0a8", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  // 빛점: 갈래마다 길이·속도·시작이 조금씩 다르다
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2 + R.range(-0.18, 0.18);
    const d0 = R.range(15, 19), st = R.range(0, 0.25), sp = R.range(0.75, 1);
    const u = Math.min(1, Math.max(0, (k - st) / (0.82 - st) * sp));
    if (u <= 0 || u >= 1) continue;
    const d = d0 * (1 - ease.inCubic(u)) + 1.5;
    const len = 2 + 4 * u;                                    // 빨라질수록 길게
    const cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= len; j++) {
      const q = j / len;                                      // 0 머리(안쪽) → 1 꼬리
      const c = q < 0.25 ? WHITE : q < 0.6 ? C[3] : C[2];
      p.blend(cx * (d + j), cy * (d + j), c, (1 - q * 0.8) * Math.min(1, u * 4));
    }
    p.light(cx * d, cy * d, C[2], 0.25);
  }
  // 오그라드는 고리 (반쯤부터)
  if (k > 0.25 && k < 0.9) {
    const v = (k - 0.25) / 0.65, rr = 13 * (1 - ease.inQuad(v)) + 2;
    sring(p, rr, 1.1, C[3], 0.3 + 0.5 * v);
  }
  // 심지: 커지다 마지막에 하얗게 번쩍
  const core = 0.8 + 3.2 * ease.inQuad(Math.min(1, k / 0.88));
  if (k > 0.86) {
    p.disc(0, 0, 5.5, WHITE, 0.9);
    p.glow(0, 0, 10, C[3], 0.8);
  } else {
    p.disc(0, 0, core + 1.2, C[2], 0.55);
    p.disc(0, 0, core, C[3], 0.9);
    p.disc(0, 0, core * 0.55, WHITE, 1);
    p.glow(0, 0, 4 + core * 2, C[2], 0.35 + 0.4 * k);
  }
}
