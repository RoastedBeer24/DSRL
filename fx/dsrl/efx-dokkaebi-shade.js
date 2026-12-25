// 도깨비 장터 중간보스 그슨대: 그림자 웅덩이. 지나온 자리에 검보랏빛 그림자가 번지며 둘레의 그림자 가닥이
// 빨려 들고(맺히는 동안), 끝에 가운데서 그림자 가시 셋이 위로 솟았다가 연기처럼 흩어진다. 1.2초.
// 게임은 재생 속도(sp)를 맞춰 0.9초 째에 가시가 솟게 한다. 웅덩이는 진짜 알파 타원, 가시는 흰 날의 검은 가시.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dokkaebi shade", desc: "A shadow pool spreads where you passed, wisps drawn into it; at the end three shadow thorns stab upward and dissolve like smoke.",
  tags: ["dsrl", "dokkaebi", "shadow", "one-shot"],
  size: [96, 104], density: 2, origin: [48, 68], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a0614", "#2a1450", "#6a3ab8", "#c09aff", "#ffffff"], seed: 8 },
};

const POP = 0.9;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  const grow = ease.outCubic(clamp(t / 0.6)), fade = 1 - clamp((t - POP - 0.05) / 0.25);
  // 웅덩이: 납작한 타원, 가장자리가 일렁인다
  const rx = 4 + 9 * grow, ry = rx * 0.38;
  if (fade > 0) p.each(-rx - 3, -ry - 3, rx + 3, ry + 3, (x, y, sx, sy) => {
    const an = Math.atan2(y / ry, x / rx), wob = 1 + 0.12 * Math.sin(an * 5 + t * 9);
    const d = Math.hypot(x / rx, y / ry) / wob;
    if (d > 1) return;
    const c = d > 0.82 ? C[2] : d > 0.55 ? C[1] : C[0];
    p.blendPx(sx, sy, c, (d > 0.82 ? 0.75 : 0.8) * fade);
  });
  // 빨려 드는 그림자 가닥 (맺히는 동안)
  if (t < POP) for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.4, 0.4), st = R.range(0, 0.45), u = clamp((t - st) / 0.45);
    if (u <= 0 || u >= 1) continue;
    const d0 = 17 * (1 - ease.inCubic(u)) + 2, len = 2 + 4 * u;
    for (let j = 0; j <= len; j++) {
      const d = d0 + j;
      p.blend(Math.cos(a) * d, Math.sin(a) * d * 0.45, j < 1 ? C[3] : C[2], (1 - j / (len + 1)) * Math.min(1, u * 4));
    }
  }
  // 가시: 가운데서 위로 솟고(빠르게) 연기처럼 흩어진다
  if (t >= POP - 0.02) {
    const u = clamp((t - POP + 0.02) / (D - POP));
    const up = ease.outExpo(clamp(u / 0.18)), go = clamp((u - 0.35) / 0.65);
    for (let i = -1; i <= 1; i++) {
      const H = (i === 0 ? 22 : 14) * up, bx = i * 5, lean = i * 0.35, w = i === 0 ? 4 : 3;
      for (let j = 0; j <= H; j += 0.5) {
        const q = j / Math.max(H, 1), ww = w * (1 - q), x = bx + lean * j, y = -j;
        for (let v = -ww; v <= ww; v += 0.5) {
          const c = Math.abs(v) > ww - 0.7 && v < 0 ? C[3] : q > 0.85 ? C[3] : C[1];
          p.blend(x + v, y - go * 6 * q, c, (1 - go) * (0.95 - 0.2 * q));
        }
      }
      if (u < 0.2) p.blend(bx + lean * H, -H, WHITE, 1);
    }
    if (u < 0.15) p.glow(0, -6, 14, C[2], 0.6 * (1 - u / 0.15));
    // 흩어지는 그림자 연기
    for (let i = 0; i < 5; i++) {
      const s = clamp((u - 0.25) / 0.75);
      if (s <= 0) break;
      const x = R.range(-7, 7), y = -R.range(4, 18) - 8 * s;
      p.disc(x, y, 1.5 + 3 * s, C[1], 0.45 * (1 - s));
    }
  }
}
