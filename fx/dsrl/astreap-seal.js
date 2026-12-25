// 아스트레아 버스트 끝 '봉인'(한 번): 화면 가운데 위에 마법진. 바깥 고리가 한 바퀴 그려지고, 다섯 별이 차례로 박히며
// 오망성 선이 이어진 뒤, 고리 안쪽의 글자 점이 돌다가 가운데로 오므라들어 흰 섬광과 여덟 갈래 빛살로 닫힌다. 0.9초.
import { fit, ease, WHITE, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea seal", desc: "A sealing circle: the outer ring is drawn around once, five stars pin in turn and a pentagram links them, glyph dots orbit inside, then everything snaps shut into the center with a white flash and eight light rays.",
  tags: ["dsrl", "library", "seal", "burst", "one-shot"],
  size: [256, 256], density: 2, origin: [128, 128], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a2266", "#8a6ae0", "#c8b8ff", "#ffd060", "#fff0b0"], seed: 41 },
};

function bline(p, x0, y0, x1, y1, c, a) {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const CLOSE = 0.6;
  const shrink = k < CLOSE ? 1 : 1 - ease.inCubic(clamp((k - CLOSE) / 0.15));
  const fade = k < CLOSE + 0.15 ? 1 : 0;
  const R0 = 44 * shrink;
  // 바깥 고리 (그려지며 돈다)
  if (fade) {
    const draw1 = clamp(k / 0.25);
    const n = Math.ceil(R0 * 7);
    for (let i = 0; i < n * draw1; i++) {
      const g = -Math.PI / 2 + (i / n) * Math.PI * 2;
      p.blend(Math.cos(g) * R0, Math.sin(g) * R0, C[2], 0.9);
      p.blend(Math.cos(g) * (R0 - 4), Math.sin(g) * (R0 - 4), C[1], 0.6);
    }
    // 두 고리 사이 글자 점
    for (let i = 0; i < 30 * draw1; i++) {
      const g = -Math.PI / 2 + (i / 30) * Math.PI * 2 + k * 2;
      const r = R0 - 2;
      p.blend(Math.cos(g) * r, Math.sin(g) * r, i % 3 ? C[1] : C[3], 0.9);
    }
    // 다섯 별과 오망성
    const pts = [];
    for (let i = 0; i < 5; i++) { const g = -Math.PI / 2 + i * Math.PI * 2 / 5 - k * 1.2; pts.push([Math.cos(g) * (R0 - 6), Math.sin(g) * (R0 - 6)]); }
    for (let i = 0; i < 5; i++) {
      const on = clamp((k - 0.12 - i * 0.04) / 0.08);
      if (on <= 0) continue;
      const [x, y] = pts[i];
      for (let d = 1; d < 5 * on + 1; d++) { p.blend(x, y - d, C[3], 1 - d / 6); p.blend(x, y + d, C[3], 1 - d / 6); p.blend(x - d, y, C[4], 1 - d / 6); p.blend(x + d, y, C[4], 1 - d / 6); }
      p.blend(x, y, WHITE, 1);
      const lk = clamp((k - 0.3 - i * 0.04) / 0.08);
      if (lk > 0) {
        const [x2, y2] = pts[(i + 2) % 5];
        bline(p, x, y, x + (x2 - x) * lk, y + (y2 - y) * lk, C[4], 0.85);
      }
    }
  }
  // 닫힘: 흰 섬광과 여덟 갈래 빛살
  if (k > CLOSE + 0.1) {
    const q = clamp((k - CLOSE - 0.1) / (0.97 - CLOSE - 0.1));
    const f = 1 - q;
    const fr = 10 * f + 2;
    p.each(-12, -12, 12, 12, (x, y, sx, sy) => { const d = Math.hypot(x + 0.5, y + 0.5); if (d < fr) p.blendPx(sx, sy, d < fr * 0.5 ? WHITE : C[4], f); });
    for (let i = 0; i < 8; i++) {
      const g = i * Math.PI / 4, L = (i % 2 ? 30 : 56) * ease.outCubic(clamp(q * 2.5)) ;
      for (let d = 2; d < L; d++) p.blend(Math.cos(g) * d, Math.sin(g) * d, d < L * 0.3 ? WHITE : i % 2 ? C[2] : C[3], f * (1 - d / L));
    }
    const rr = 6 + 54 * ease.outCubic(q);
    for (let i = 0; i < 300; i++) { const g = i / 300 * Math.PI * 2; p.blend(Math.cos(g) * rr, Math.sin(g) * rr, C[2], 0.7 * f); }
  }
}
