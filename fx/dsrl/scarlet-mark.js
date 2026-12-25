// 스칼렛: 포격 표적 (1.0초. 게임이 sp 로 예고 시간에 맞춘다. 원점이 탄착점). 유령 앵무새가 짚은 자리에 뜬다.
// 청록 망원경 고리가 크게 나타나 조여 들고, 네 귀의 눈금이 따라 들어온다. 가운데 진홍 X 표가 점점 빨리 깜빡이고,
// 떨어지는 포탄의 그림자(어두운 타원)가 커진다. 끝에 고리가 하얗게 한 번 번쩍인다(그 순간 포탄이 터진다).
// 색: palette(X 표·그림자 테, 진홍), ghost(고리)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export const meta = {
  name: "DSRL scarlet bombard mark", desc: "A bombardment target: a teal spyglass ring tightening with four ticks, a crimson X blinking faster, the falling shot's shadow growing, a white blink at the end.",
  tags: ["dsrl", "pirate", "ui", "telegraph", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#3a0610", "#9a1828", "#ff4a5a", "#ffb0b8", "#ffffff"],
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const S = fit(o.palette, 5), G = fit(o.ghost, 5), D = meta.duration, k = t / D;
  if (k >= 0.99) return;
  const born = ease.outCubic(clamp(t / 0.15));
  const r = 26 - 13 * ease.inOutQuad(clamp(k / 0.92));
  const fin = k > 0.9;
  // 그림자: 떨어지는 포탄이 가까워질수록 커지고 짙어진다 (반투명)
  const sr = 2 + 7 * ease.inQuad(k);
  p.each(-sr - 1, -sr * 0.6 - 1, sr + 1, sr * 0.6 + 1, (x, y, sx, sy) => {
    const d = Math.hypot(x / sr, y / (sr * 0.6));
    if (d > 1) return;
    p.blendPx(sx, sy, d > 0.8 ? S[1] : S[0], (0.25 + 0.45 * k) * born);
  });
  // 고리 (점선이 천천히 돈다)
  p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y) - r);
    if (d > 1.1) return;
    const a = Math.atan2(y, x) + t * 2.4;
    const dash = Math.floor(((a + Math.PI) / (Math.PI * 2)) * 16) % 2 === 0;
    if (!dash && !fin) return;
    p.blendPx(sx, sy, fin ? WHITE : G[3], (1 - d / 1.1) * 0.95 * born);
  });
  p.each(-r - 4, -r - 4, r + 4, r + 4, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y) - r - 2.5);
    if (d < 0.6) p.blendPx(sx, sy, G[1], 0.35 * born);
  });
  // 네 귀 눈금: 고리 바깥에서 안쪽을 가리킨다
  for (let i = 0; i < 4; i++) {
    const a = i * Math.PI / 2 - t * 0.8, c = Math.cos(a), s = Math.sin(a);
    lineB(p, c * (r + 2), s * (r + 2), c * (r - 4), s * (r - 4), fin ? WHITE : G[4], 0.95 * born);
  }
  // 가운데 X: 점점 빨리 깜빡인다
  const blink = Math.sin(t * (10 + 30 * k)) > -0.2 || fin;
  if (blink) {
    const x = 3 + 1.5 * (1 - k);
    lineB(p, -x, -x, x, x, fin ? WHITE : S[2], born);
    lineB(p, -x, x, x, -x, fin ? WHITE : S[2], born);
    p.blend(0, 0, WHITE, born);
    p.light(0, 0, S[2], 0.3 * born);
  }
}
