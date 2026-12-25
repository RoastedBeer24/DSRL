// 마이트의 천칭 저울대: 금 막대에 청금석을 박고, 가운데 매듭에 날개 편 해 원반, 양 끝에 고리. 가운데가 기준점(받침점). 2배 밀도.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL maite balance beam", desc: "Golden balance beam inlaid with lapis, winged sun disc at the pivot, ringed tips.",
  tags: ["dsrl", "prop"], size: [416, 56], origin: [208, 28], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#3a2408", "#7a5214", "#c8922a", "#ffd766", "#fff6c8", "#1d3f9a", "#5a9cf0"] },
};
const L = 192;
export function draw(p, t, o) {
  const C = fit(o.palette, 7), gold = (k) => k > 0.85 ? C[4] : k > 0.6 ? C[3] : k > 0.32 ? C[2] : C[1];
  p.each(-208, -28, 208, 28, (x, y, sx, sy) => {
    const ax = Math.abs(x + 0.5), u = ax / L;
    // 끝 고리
    const re = Math.abs(Math.hypot(ax - L, y + 0.5) - 5); if (re < 2) { p.blendPx(sx, sy, re > 1.3 ? C[0] : gold(0.7 - y * 0.1), 1); return; }
    // 해 원반
    const r = Math.hypot(x + 0.5, y + 0.5);
    if (r < 13) { p.blendPx(sx, sy, r > 11.6 ? C[0] : r > 8.6 ? gold(0.62 - y / 22) : r > 7.4 ? C[0] : r > 5 ? C[5] : C[6], 1); if (Math.hypot(x + 2.5, y + 2.5) < 1.6) p.blendPx(sx, sy, WHITE, 1); return; }
    // 날개: 깃 세 겹이 막대 위로 펼쳐진다
    if (ax < 62 && y < 3) { const f = 1 - (ax - 10) / 52, h = 19 * Math.sin(Math.min(1, (ax - 8) / 16) * Math.PI / 2) * f ** 0.55 + 2, d = -y; if (d < h) { const q = ((ax + d * 0.55) % 8) / 8, row = Math.floor(d / h * 3); p.blendPx(sx, sy, d > h - 1.6 || q < 0.14 ? C[0] : row === 1 ? (q < 0.5 ? C[5] : C[6]) : gold(0.35 + 0.5 * (1 - q) + 0.1 * row), 1); return; } }
    // 막대: 끝으로 갈수록 가늘다
    const w = 6.2 - 2.4 * u; if (ax > L - 4 || Math.abs(y + 0.5) > w) return;
    const v = (y + 0.5) / w, seg = (ax % 26) - 13;
    if (Math.abs(v) > 0.8) { p.blendPx(sx, sy, C[0], 1); return; }
    if (ax > 66 && Math.abs(seg) / 5.5 + Math.abs(v) / 0.95 < 1) { p.blendPx(sx, sy, v < -0.15 ? C[6] : C[5], 1); return; }
    if (Math.abs(Math.abs(seg) - 10) < 1) { p.blendPx(sx, sy, C[1], 1); return; }
    p.blendPx(sx, sy, gold(0.55 - v * 0.6), 1);
  });
}
