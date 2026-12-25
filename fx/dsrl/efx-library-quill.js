// 별의 도서관 아스트레아 '낭독': 보이지 않는 깃펜이 화면 위를 왼쪽에서 오른쪽으로 빠르게 그으며 빛나는 글자 획을 남기고,
// 획은 잠시 반짝이다 가루가 되어 흩어진다(그 줄에서 글줄 탄이 내려온다). 오른쪽으로 쓴다. 0.9초.
// 글자 획은 짧은 꺾인 선(가짜 문자), 펜 끝은 흰 빛과 금빛 꼬리.
import { fit, ease, WHITE, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL library quill", desc: "An unseen quill sweeps left to right across the screen, leaving glowing glyph strokes that shimmer then crumble into dust. Writes to the right.",
  tags: ["dsrl", "library", "arcane", "one-shot"],
  size: [576, 64], density: 2, origin: [28, 28], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0a3a", "#6a4ab8", "#c0a8ff", "#fff0c0", "#ffffff"], seed: 3 },
};

const W = 270;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const sd = o.seed || 0;
  const pen = W * ease.inOutQuad(clamp(t / 0.4));                 // 펜 끝 자리
  // 글자 획: 9px 칸마다 한 글자 (칸마다 다른 꺾인 선 셋)
  for (let c = 0; c * 9 < pen; c++) {
    const x0 = c * 9 + 2, born = clamp(t / 0.4) * W > x0 ? (x0 / W) * 0.4 : 1, age = t - born;
    const life = clamp(age / 0.5), crumble = clamp((t - 0.45 - (x0 / W) * 0.25) / 0.25);
    if (crumble >= 1) continue;
    const a = (age < 0.06 ? 1 : 0.85) * (1 - crumble);
    for (let s = 0; s < 3; s++) {
      const r = (q) => rand(c * 7 + s * 3 + q, sd);
      const x1 = x0 + r(1) * 5, y1 = -3 + r(2) * 6, x2 = x0 + r(3) * 5, y2 = -3 + r(4) * 6;
      const n = Math.max(1, Math.round(Math.hypot(x2 - x1, y2 - y1) * 2));
      for (let j = 0; j <= n; j++) {
        const q = j / n, x = x1 + (x2 - x1) * q, y = y1 + (y2 - y1) * q + crumble * 4 * r(5);
        p.blend(x, y, age < 0.08 ? WHITE : life < 0.5 ? C[3] : C[2], a);
      }
    }
    if (crumble > 0) p.blend(x0 + 2, 4 + crumble * 6, C[3], 0.6 * (1 - crumble));
  }
  // 펜 끝: 흰 빛 + 뒤로 짧은 금빛 꼬리
  if (t < 0.42) {
    for (let j = 0; j < 14; j++) p.blend(pen - j, Math.sin((pen - j) * 0.5) * 1.5, j < 3 ? WHITE : C[3], 1 - j / 14);
    p.disc(pen, 0, 1.8, WHITE, 0.95);
    p.glow(pen, 0, 10, C[3], 0.6);
  }
}
