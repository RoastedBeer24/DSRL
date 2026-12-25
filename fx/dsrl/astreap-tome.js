// 아스트레아 버스트 '금서 개방'(한 번, 마지막 칸은 펼친 채로 이어 그린다): 금 사슬이 X 자로 감긴 남보라 금서가
// 떨리다가 사슬이 끊어져 금빛 고리 조각이 튀고, 표지가 양쪽으로 열리며 책장 사이에서 별빛 기둥이 솟고
// 책장 몇 장이 펄럭인다. 표지에는 금빛 초승달. 0.8초.
import { fit, ease, WHITE, clamp, Rng, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea forbidden tome", desc: "An indigo grimoire bound by crossed gold chains trembles, the chains snap and gold links fly, the covers swing open and a pillar of starlight rises from the pages while a few pages flutter. A gold crescent on the cover.",
  tags: ["dsrl", "library", "book", "burst", "one-shot"],
  size: [224, 160], density: 2, origin: [112, 104], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#140f30", "#2a2266", "#4a3aa8", "#8a6ae0", "#c8b8ff", "#ece4ff", "#ffd060", "#fff0b0"], seed: 31 },
};

function bline(p, x0, y0, x1, y1, c, a) {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 8), k = t / meta.duration, R = new Rng(o.seed);
  const SNAP = 0.28, OPEN = 0.62;
  const shake = k < SNAP ? Math.round(Math.sin(t * 90) * (k / SNAP) * 1.2) : 0;
  const op = ease.outBack(clamp((k - SNAP) / (OPEN - SNAP)), 1.2);   // 0 닫힘 → 1 펼침
  const H = 30, bw = 16;                                            // 책 높이, 표지 한쪽 폭
  // 빛기둥 (책장 사이에서 위로)
  if (k > SNAP) {
    const lk = clamp((k - SNAP) / 0.2), w = 6 + 10 * op;
    for (let y = -2; y > -52; y--) {
      const v = -y / 52;
      for (let x = -w; x <= w; x++) {
        const q = Math.abs(x) / w;
        if (q > 1) continue;
        const c = q < 0.25 ? WHITE : q < 0.6 ? C[5] : C[4];
        p.blend(x, y - 4, c, lk * (1 - v) * (1 - q * q) * 0.75);
      }
    }
  }
  // 표지 둘: 가운데 등(x=0)에서 양옆으로. 닫힌 동안은 표지 한 장(폭 bw), 펼치면 양쪽 책장(폭 bw*1.7)이 된다.
  // 책장 윗변은 한 장마다 위로 부풀고 등 쪽이 살짝 꺼진다
  for (const sd of [-1, 1]) {
    const W = k < SNAP ? bw * 0.5 : bw * (0.5 + 1.2 * op);
    for (let x = 0; x <= W; x++) {
      const u = x / Math.max(1, W);
      const bulge = op * 3 * Math.sin(Math.PI * Math.min(1, u * 1.1));
      const yt = -H / 2 - bulge + op * 1.5 * (1 - u), yb = H / 2 - bulge * 0.4;
      for (let y = Math.ceil(yt); y <= yb; y++) {
        const edge = x >= W - 0.7 || y <= yt + 0.6 || y >= yb - 0.6;
        let c;
        if (op > 0.05 && x < W - 1.5 && y < yb - 1.2) {
          const line = Math.round(y - yt) % 4 === 2 && u > 0.12 && u < 0.88 && Math.sin(x * 1.9 + y) > -0.3;
          c = line ? C[3] : mix(C[5], C[4], 0.15 + 0.5 * u);
        } else c = edge ? C[6] : mix(C[2], C[1], u);
        p.blend(sd * x + shake, y - 18, c, 1);
      }
      // 책장 아래 두께(종이 겹)
      if (op > 0.05) p.blend(sd * x + shake, yb - 18 + 1, C[2], 1);
    }
  }
  // 닫힌 표지의 금빛 초승달 (한 번만)
  if (op < 0.1) {
    p.each(-6, -8, 6, 8, (x, y, sx, sy) => {
      const a = Math.hypot(x, y), b = Math.hypot(x + 2.2, y - 1);
      if (a < 5.5 && b > 4.5) p.blendPx(sx + shake, sy - 18, a > 4.6 ? C[7] : C[6], 1);
    });
  }
  // 등(가운데) 빛줄
  if (op < 0.05) for (let y = -H / 2; y <= H / 2; y++) p.blend(shake, y - 18, C[6], 0.35);
  else for (let y = -H / 2 + 1.5; y <= H / 2; y++) p.blend(shake, y - 18, WHITE, 0.8);
  // 금 사슬 X: 끊어지기 전까지 감겨 있다가, 끊어지면 고리 조각이 튄다
  if (k < SNAP) {
    for (const sd of [-1, 1]) {
      for (let i = 0; i <= 12; i++) {
        const u = i / 12, x = (-bw * 0.7 + u * bw * 1.4) * sd, y = -18 - H / 2 + 2 + u * (H - 4);
        p.blend(x + shake, y, i % 2 ? C[6] : C[7], 1);
        p.blend(x + shake + 1, y, C[6], 0.6);
      }
    }
  } else {
    const q = clamp((k - SNAP) / 0.4);
    for (let i = 0; i < 18; i++) {
      const a = R.range(0, Math.PI * 2), v = R.range(20, 46), x = Math.cos(a) * v * ease.outQuad(q), y = -18 + Math.sin(a) * v * ease.outQuad(q) + 12 * q * q;
      if (q < 1) { p.blend(x, y, i % 2 ? C[6] : C[7], 1 - q); p.blend(x + 1, y, C[6], (1 - q) * 0.6); }
    }
    // 끊어지는 순간 흰 섬광 고리
    const rk = clamp((k - SNAP) / 0.25);
    if (rk < 1) { const r = 6 + 30 * ease.outCubic(rk); for (let i = 0; i < 160; i++) { const g = i / 160 * Math.PI * 2; p.blend(Math.cos(g) * r, -18 + Math.sin(g) * r * 0.6, rk < 0.3 ? WHITE : C[4], 0.8 * (1 - rk)); } }
  }
  // 펄럭이는 책장: 등에서 위로 휘어 넘어간다
  if (k > OPEN - 0.15) {
    for (let j = 0; j < 3; j++) {
      const q = clamp((k - (OPEN - 0.15) - j * 0.06) / 0.3);
      if (q <= 0) continue;
      const ang = Math.PI * (0.1 + 0.8 * ease.inOutSine(q)) * (j % 2 ? 1 : -1) * 0.5 + (j % 2 ? 0 : Math.PI);
      const L = 14, ax = Math.cos(Math.PI / 2 + (j % 2 ? -1 : 1) * Math.PI * 0.45 * (1 - q)) * L;
      bline(p, 0, -18 - H / 2 + 4, ax * (j % 2 ? 1 : -1) * 0.9, -18 - H / 2 - 10 * Math.sin(Math.PI * q), C[5], 0.7 * (1 - q * 0.6));
      void ang;
    }
  }
  // 솟는 글자 점
  if (k > SNAP) {
    for (let i = 0; i < 24; i++) {
      const born = SNAP + R.range(0, 0.5), q = (k - born) / 0.35;
      if (q <= 0 || q >= 1) continue;
      const x = R.range(-12, 12) + Math.sin(q * 6 + i) * 2, y = -24 - 34 * ease.outQuad(q);
      p.blend(x, y, i % 3 === 0 ? C[6] : C[4], 1 - q);
    }
  }
}
