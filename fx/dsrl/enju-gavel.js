// 엔쥬(꼬마 염라 판관): 판결봉이 '탕!' (0.7초). 3페이즈의 판결봉 충격파, 바닥 패턴의 판결 선고 때.
// 0~0.06초 네 갈래 빛살(십자 + 엇갈린 짧은 빛살)이 번쩍 → 금빛 고리 둘이 반 박자 어긋나 퍼지며 가늘어지고,
// 둘레로 집중선 같은 빛줄기가 튀어 나갔다 사그라진다. 가운데에 지옥불 주황 잔광이 잠깐 남는다.
// 색: palette(금, 어두운 → 밝은), accent(지옥불)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL enju gavel strike", desc: "A gavel bang: a four-point white flare, two gold rings half a beat apart spreading and thinning, radial speed streaks flying out, an orange afterglow at the center.",
  tags: ["dsrl", "underworld", "impact", "one-shot"],
  size: [192, 192], density: 2, origin: [96, 96], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a3a08", "#b07a18", "#ffd24a", "#fff0a0", "#ffffff"],
    accent: ["#7a1a08", "#ff6a1a", "#ffb060"], seed: 4,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 3), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 빛살: 십자(길게) + 엇갈린 빛살(짧게)
  const f = clamp(1 - t / 0.2);
  if (f > 0) {
    const L = 10 + 26 * ease.outExpo(clamp(t / 0.08)), l2 = L * 0.45;
    for (const [dx, dy, ln] of [[1, 0, L], [-1, 0, L], [0, 1, L], [0, -1, L], [0.7, 0.7, l2], [-0.7, 0.7, l2], [0.7, -0.7, l2], [-0.7, -0.7, l2]]) {
      for (let s = 0; s <= ln; s += 0.5) {
        const u = s / ln, a = f * (1 - u);
        p.blend(dx * s, dy * s, u < 0.3 ? WHITE : C[3], a);
        if (ln === L && u < 0.6) { p.blend(dx * s + dy, dy * s + dx, C[2], a * 0.5); p.blend(dx * s - dy, dy * s - dx, C[2], a * 0.5); }
      }
    }
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95 * f);
  }
  // 금빛 고리 둘 (두 번째는 반 박자 늦게)
  for (const [t0, r0, r1] of [[0.0, 6, 40], [0.12, 4, 30]]) {
    const s = clamp((t - t0) / 0.45);
    if (s <= 0 || s >= 1) continue;
    const r = r0 + (r1 - r0) * ease.outCubic(s), w = 2.5 * (1 - s) + 0.5;
    p.ring(0, 0, r, w, s < 0.25 ? C[4] : s < 0.55 ? C[3] : C[2], 0.95 * (1 - s * 0.7));
  }
  // 집중선 빛줄기
  for (let i = 0; i < 14; i++) {
    const a = (i / 14) * Math.PI * 2 + R.range(-0.12, 0.12), d0 = R.range(10, 16), ln = R.range(6, 12), st = R.range(0, 0.06);
    const s = clamp((t - st) / 0.35);
    if (s <= 0 || s >= 1) continue;
    const d = d0 + 26 * ease.outQuart(s), l = ln * (1 - s);
    for (let j = 0; j <= l; j += 0.5) p.blend(Math.cos(a) * (d + j), Math.sin(a) * (d + j), j < 1.5 ? C[4] : C[2], (1 - s) * (1 - j / (l + 1)));
  }
  // 가운데 지옥불 잔광
  const g = clamp((t - 0.05) / 0.5);
  if (g > 0 && g < 1) {
    p.disc(0, 0, 5 * (1 - g) + 1, A[1], 0.7 * (1 - g));
    p.disc(0, 0, 2.5 * (1 - g), A[2], 0.8 * (1 - g));
  }
}
