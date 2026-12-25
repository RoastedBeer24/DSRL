// 뿜어 나오는 증기 (발레리): 가운데가 희게 차고 가장자리가 뭉게뭉게 말린다. 가로로 이어진다.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-steam", desc: "A wall of venting steam: white hot core, billowing rims. Tiles across.",
  tags: ["dsrl", "strip"], size: [512, 128], origin: [256, 64], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#b06a3c", "#ffc98a", "#fff0d8", "#ffffff"] },
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, n, s) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v), h = (q, r) => hash(((q % n) + n) % n, r, s); return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b; };
export function draw(p, t, o) {
  const C = fit(o.palette, 4);
  p.each(-256, -64, 256, 64, (px, y, sx, sy) => {
    const x = px + 256, v = Math.abs(y + 0.5) / 64, s = y > 0 ? 3 : 11;
    let best = -1, lit = 0;
    for (let k = -2; k <= 2; k++) { const i = Math.floor(x / 32) + k, m = ((i % 16) + 16) % 16, cx = i * 32 + 14 * hash(m, s, 1), r = 20 + 12 * hash(m, s, 2), cy = 58 - r + 3 * hash(m, s, 3), d = 1 - Math.hypot(x - cx, Math.abs(y) - cy) / r; if (d > best) { best = d; lit = 0.55 - (y - Math.sign(y) * cy) / r * 0.35; } }
    const n = nz(x / 16, y / 12 + 30, 32, 4) - 0.5, core = 1 - v * 1.5 + n * 0.5;
    if (core > 0.28) { p.blendPx(sx, sy, WHITE, 1); return; }
    if (best > 0) { const k = lit + n * 0.5; p.blendPx(sx, sy, k > 0.62 ? C[3] : k > 0.42 ? C[2] : k > 0.25 ? C[1] : C[0], clamp(best * 5)); return; }
    if (core > 0) p.blendPx(sx, sy, C[2], 1);
  });
}
