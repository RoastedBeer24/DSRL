// 갈라진 바닥 (발레리): 어두운 틈 속에서 쇳물빛이 새어 나오고 곁금이 뻗는다. 가로로 이어진다.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-crack", desc: "A jagged glowing fissure with hairline side cracks. Tiles across.",
  tags: ["dsrl", "strip"], size: [512, 64], origin: [256, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#1a0608", "#7a1c10", "#f06a20", "#ffd080"] },
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, n, s) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v), h = (q, r) => hash(((q % n) + n) % n, r, s); return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b; };
export function draw(p, t, o) {
  const C = fit(o.palette, 4);
  const mid = (x) => { const s = 32, i = Math.floor(x / s), u = x / s - i, h = (q) => (hash(((q % 16) + 16) % 16, 1, 2) - 0.5) * 30; return h(i) * (1 - u) + h(i + 1) * u + (nz(x / 8, 1, 64, 3) - 0.5) * 5; };
  p.each(-256, -32, 256, 32, (px, y, sx, sy) => {
    const x = px + 256, d = Math.abs(y - mid(x)), w = 2.6 + 2.6 * nz(x / 16, 5, 32, 6);
    if (d < w * 0.35) { p.blendPx(sx, sy, mix(C[3], WHITE, 0.5), 1); return; }
    if (d < w * 0.7) { p.blendPx(sx, sy, C[3], 1); return; }
    if (d < w) { p.blendPx(sx, sy, C[2], 1); return; }
    if (d < w + 1.8) { p.blendPx(sx, sy, C[0], 0.95); return; }
    // 곁금: 꺾인 자리마다 위아래로 비스듬히
    for (let k = -1; k <= 1; k++) {
      const i = Math.floor(x / 32) + k, bx = i * 32, dir = hash(((i % 16) + 16) % 16, 4, 1) < 0.5 ? -1 : 1, by = mid(bx), L = 12 + 14 * hash(((i % 16) + 16) % 16, 6, 1), q = (y - by) * dir;
      if (q > 0 && q < L) { const lx = bx + q * 0.7 + (nz(q / 4, i & 15, 64, 8) - 0.5) * 5, e = Math.abs(x - lx), wd = 1.7 * (1 - q / L) + 0.4; if (e < wd) { p.blendPx(sx, sy, e < wd * 0.5 ? C[2] : C[0], 0.95); return; } }
    }
    const g = clamp(1 - (d - w) / 13); if (g > 0) p.blendPx(sx, sy, C[1], g * g * 0.45);
  });
}
