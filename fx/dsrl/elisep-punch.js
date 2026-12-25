// 엘리제(플레이어) 태엽 팔 주먹 명중: 오른쪽으로 내지른 일격. 흰 섬광 한 장, 주먹 끝에서 납작한 충격 고리가 앞으로 쏠려 퍼지고,
// 앞쪽 부채꼴로 속도선 여섯, 양옆(위·아래)으로 피스톤 증기가 뿜어져 나와 부풀며 옅어진다. 놋쇠 불티 몇 개. 0.4초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL elisep punch", desc: "A clockwork punch impact facing right: one white flash, a squashed shock ring skewed forward, six speed lines, steam jets blasting out to both sides, brass sparks.",
  tags: ["dsrl", "impact", "melee", "steam", "one-shot"],
  size: [104, 104], density: 2, origin: [44, 52], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 7 },
};

const S1 = hex("#9a948a"), S2 = hex("#d8d2c4"), S3 = hex("#f6f2ea");

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 섬광
  if (t < 0.045) { p.disc(0, 0, 7, WHITE, 1); p.disc(0, 0, 10, C[3], 0.5); }
  else if (t < 0.09) { p.disc(1, 0, 4, WHITE, 0.9); p.disc(1, 0, 6, C[3], 0.5); }
  // 충격 고리: 가로로 눌린 타원, 앞쪽(+x)으로 쏠린다
  const u = clamp(t / 0.24);
  if (u < 1) {
    const rr = 3 + 15 * ease.outExpo(u), w = u < 0.3 ? 1.6 : 1.0;
    p.each(-rr, -rr - 2, rr * 1.4 + 3, rr + 2, (x, y, sx, sy) => {
      const xx = (x - rr * 0.35) / 0.7, d = Math.abs(Math.hypot(xx, y) - rr);
      if (d < w) p.blendPx(sx, sy, u < 0.25 ? WHITE : C[3], (1 - u) * (1 - d / w) * (x > -rr * 0.3 ? 1 : 0.45));
    });
  }
  // 속도선: 앞쪽 부채꼴
  for (let i = 0; i < 6; i++) {
    const a = (i - 2.5) * 0.22 + R.range(-0.05, 0.05), st = R.range(0, 0.05), s = clamp((t - st) / 0.2);
    if (s <= 0 || s >= 1) continue;
    const d0 = 6 + 16 * ease.outCubic(s), d1 = d0 + 7 * (1 - s);
    p.line(Math.cos(a) * d0, Math.sin(a) * d0, Math.cos(a) * d1, Math.sin(a) * d1, s < 0.4 ? WHITE : C[3], 1 - s);
  }
  // 피스톤 증기: 위·아래로 뿜는다
  for (let side = -1; side <= 1; side += 2) {
    for (let i = 0; i < 5; i++) {
      const st = 0.02 + i * 0.02 + R.range(0, 0.02), life = R.range(0.22, 0.32), s = clamp((t - st) / life);
      if (s <= 0 || s >= 1) continue;
      const a = side * (Math.PI / 2 + R.range(-0.5, 0.3)), d = 4 + R.range(10, 18) * ease.outQuart(s);
      const x = Math.cos(a) * d - 3 * s, y = Math.sin(a) * d, r = 1.5 + 3.5 * ease.outCubic(s);
      p.disc(x, y, r, (q, g) => (Math.sin(g) < -0.2 ? S3 : q > 0.6 ? S1 : S2), (q) => 0.55 * (1 - s) * (1 - q * q));
    }
  }
  // 놋쇠 불티
  for (let i = 0; i < 6; i++) {
    const a = R.range(-1.1, 1.1), v = R.range(10, 18), life = R.range(0.5, 0.9), s = clamp(k / life);
    if (s >= 1) continue;
    const d = 3 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d + 6 * s * s;
    p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.5 * (1 - s));
  }
}
