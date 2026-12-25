// 스카디: 화살비 표적 (1.0초. 게임이 sp 로 예고 시간에 맞춘다. 원점이 떨어질 자리). 하늘로 쏜 화살이 떨어질 자리에 뜬다.
// 눈 위에 점선 고리가 크게 나타나 조여 들고, 가운데 화살 그림자(남색 쐐기 셋)가 짙어지며, 눈금 넷이 따라 들어온다.
// 끝에 고리가 하얗게 한 번 번쩍인다(그 순간 화살이 꽂힌다).
// 색: palette(얼음, 어두운 → 밝은), navy(그림자)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi arrow-rain mark", desc: "Where the volley will land: a dotted ice ring tightens on the snow, three navy arrow shadows darken in the middle, four ticks follow in, and a white blink at the end.",
  tags: ["dsrl", "ice", "ui", "telegraph", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 2), D = meta.duration, k = t / D;
  if (k >= 0.99) return;
  const born = ease.outCubic(clamp(t / 0.15));
  const r = 24 - 10 * ease.inOutQuad(clamp(k / 0.9));
  const fin = k > 0.88;
  // 눈 위 옅은 원판
  p.each(-r, -r, r, r, (x, y, sx, sy) => {
    const d = Math.hypot(x, y * 1.15) / r;
    if (d > 1) return;
    p.blendPx(sx, sy, C[1], 0.12 * born);
  });
  // 점선 고리 (천천히 돈다)
  p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y * 1.15) - r);
    if (d > 1.1) return;
    const a = Math.atan2(y, x) - t * 1.6;
    const dash = Math.floor(((a + Math.PI) / (Math.PI * 2)) * 18) % 2 === 0;
    if (!dash && !fin) return;
    p.blendPx(sx, sy, fin ? WHITE : C[3], (1 - d / 1.1) * 0.95 * born);
  });
  // 눈금 넷
  for (let i = 0; i < 4; i++) {
    const a = i * Math.PI / 2 + Math.PI / 4, c = Math.cos(a), s = Math.sin(a) / 1.15;
    for (let l = -2; l <= 3; l++) p.blend(c * (r + l), s * (r + l), fin ? WHITE : C[4], 0.9 * born);
  }
  // 화살 그림자: 위에서 비스듬히 꽂힐 쐐기 셋이 점점 짙어진다
  const sk = ease.inQuad(k);
  for (const [dx, dy] of [[-4, 1], [0, -1], [4, 1]]) {
    for (let l = 0; l < 5; l++) {
      const w = (5 - l) * 0.35;
      for (let q = -w; q <= w; q += 0.5) p.blend(dx + q, dy - l, N[1], (0.25 + 0.65 * sk) * born);
    }
  }
  if (fin) { p.blend(0, 0, WHITE, 1); p.light(0, 0, C[3], 0.5); }
}
