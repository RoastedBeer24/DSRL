// 엔쥬(꼬마 염라 판관): '죄(罪)' 도장이 쾅 찍힘 (1.2초). 3페이즈 판결의 도장, 글자를 다 쓴 뒤 찍는 낙관, 니힐 메아리.
// 0~0.05초 네모난 흰 섬광 → 인주 자국(진홍 네모 테 + 罪 글자)이 살짝 튀어 올랐다 눌러앉고(찍힌 반동),
// 충격파 고리가 흰빛 → 주황 → 진홍으로 퍼지며 가늘어진다. 네 귀퉁이에서 금빛 불티, 둘레로 인주 방울이 튄다.
// 자국은 0.8초까지 남았다가 가장자리부터 마른 듯 부스러지며 사라진다.
// 색: palette(인주, 어두운 → 밝은), accent(금)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL enju guilty seal stamp", desc: "A square seal slams down: a white square flash, a crimson seal print with a bold glyph bounces and settles, a shock ring spreads white to orange to crimson, gold sparks fly from the corners, ink flecks splash; the print crumbles away.",
  tags: ["dsrl", "underworld", "impact", "one-shot"],
  size: [176, 176], density: 2, origin: [88, 88], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0408", "#7a0c16", "#d8202a", "#ff6a3a", "#ffd0a8"],
    accent: ["#6a4a10", "#ffd24a", "#fff4c4"], seed: 7,
  },
};

// 罪: 위는 그물(罒), 아래는 아닐 비(非). 11×11
const GLYPH = [
  "###########",
  "#..#...#..#",
  "#..#...#..#",
  "###########",
  "....#.#....",
  "###.#.#.###",
  "....#.#....",
  ".##.#.#.##.",
  "....#.#....",
  "###.#.#.###",
  "...#..#....",
];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 3), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const H = 14;   // 인면 반 너비
  // 섬광
  if (t < 0.06) {
    const f = 1 - t / 0.06, h = H + 4 * (1 - f);
    for (let y = -h; y <= h; y++) for (let x = -h; x <= h; x++) p.blend(x, y, WHITE, 0.85 * f);
  }
  // 충격파 고리
  const s = clamp((t - 0.02) / 0.4);
  if (s > 0 && s < 1) {
    const r = 16 + 26 * ease.outCubic(s), w = 3 * (1 - s) + 0.6;
    const col = s < 0.2 ? WHITE : s < 0.5 ? C[4] : s < 0.75 ? C[3] : C[2];
    p.ring(0, 0, r, w, col, 0.95 * (1 - s * 0.6));
    if (s < 0.5) p.ring(0, 0, r - w - 1.5, 0.8, C[2], 0.5 * (1 - s * 2));
  }
  // 인주 자국: 살짝 튀어 올랐다 눌러앉는다 (0.03~0.16), 0.8초부터 부스러진다
  const pop = t < 0.03 ? 0 : t < 0.09 ? 1 + 0.18 * ease.outQuad((t - 0.03) / 0.06) : 1 + 0.18 * (1 - ease.outCubic(clamp((t - 0.09) / 0.1)));
  if (pop > 0) {
    const crum = clamp((k - 0.62) / 0.33);
    const hh = Math.round(H * pop);
    const hot = t < 0.16;
    const keep = (x, y) => {
      if (crum <= 0) return true;
      const e = Math.max(Math.abs(x), Math.abs(y)) / hh;   // 가장자리부터 부스러진다
      const n = ((x * 73856093) ^ (y * 19349663) ^ o.seed) >>> 0;
      return (n % 1000) / 1000 > crum * (0.6 + 0.8 * e);
    };
    for (let y = -hh; y <= hh; y++) for (let x = -hh; x <= hh; x++) {
      if (!keep(x, y)) continue;
      const edge = Math.max(Math.abs(x), Math.abs(y));
      if (edge >= hh - 1) p.blend(x, y, hot ? C[4] : C[3], 0.95);
      else if (edge >= hh - 2) p.blend(x, y, C[1], 0.85);
      else p.blend(x, y, C[1], 0.55);
    }
    // 글자: 11×11 을 두 배로 (가운데)
    const sc = 2 * pop, gx = -11 * pop, gy = -11 * pop;
    for (let j = 0; j < 11; j++) for (let i = 0; i < 11; i++) {
      if (GLYPH[j][i] !== "#") continue;
      for (let v = 0; v < 2; v++) for (let u = 0; u < 2; u++) {
        const x = Math.round(gx + i * sc + u), y = Math.round(gy + j * sc + v);
        if (!keep(x, y)) continue;
        p.blend(x, y, hot ? WHITE : C[4], 0.97);
      }
    }
  }
  // 네 귀퉁이 금빛 불티
  for (let c = 0; c < 4; c++) {
    const ca = Math.PI / 4 + c * Math.PI / 2;
    for (let i = 0; i < 3; i++) {
      const a = ca + R.range(-0.35, 0.35), sp = R.range(16, 30), life = R.range(0.35, 0.6);
      const u = clamp(t / life);
      if (u >= 1) continue;
      const d = H * 1.2 + sp * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 6 * u * u;
      p.blend(x, y, u < 0.3 ? A[2] : A[1], 1 - u);
      p.blend(x - Math.cos(a), y - Math.sin(a), A[1], 0.6 * (1 - u));
      p.blend(x - Math.cos(a) * 2, y - Math.sin(a) * 2, A[0], 0.4 * (1 - u));
    }
  }
  // 둘레로 튀는 인주 방울
  for (let i = 0; i < 14; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(10, 22), life = R.range(0.4, 0.8), rr = R.range(0.6, 1.4);
    const u = clamp((t - 0.03) / life);
    if (u <= 0 || u >= 1) continue;
    const d = H + 2 + sp * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d + 4 * u * u;
    p.disc(x, y, rr * (1 - u * 0.5), C[2], 0.95 * (1 - u));
    p.blend(x, y, C[4], 0.7 * (1 - u));
  }
}
