// 무(無)로 지워진 자리: 새까만 바탕에 옅은 보라 성운과 먼 별. 가로로 이어진다 (위쪽이 안쪽 = 남은 화면. 뜯긴 테가 있다).
import { fit, clamp, mix, WHITE } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-void", desc: "Erased space: pitch black with faint violet nebula folds and pin stars; the top edge is a torn, glowing lip. Tiles across.",
  tags: ["dsrl", "strip", "tile"], size: [256, 96], origin: [128, 48], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#030106", "#1c0c34", "#4a2488", "#a060ff"] },
};
const W = 256;
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const noise = (x, y, cx, cy, s) => { const n = W / cx, gx = x / cx, gy = y / cy, i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s); return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv; };
export function draw(p, t, o) {
  const C = fit(o.palette, 4);
  p.each(-128, -48, 128, 48, (X, Y, sx, sy) => {
    const x = X + 128, y = Y + 48, lip = 3 + 2.6 * noise(x, 0, 16, 9, 1) + 1.8 * noise(x, 0, 4, 9, 2), d = y - lip;
    if (d < 0) { const k = clamp(1 + d / 2.4) ** 2 * 0.6; if (k > 0.02) p.blendPx(sx, sy, C[3], k); return; }
    const w = noise(x, y, 64, 34, 3), n = 0.6 * noise(x + 40 * w, y + 24 * w, 32, 20, 4) + 0.4 * noise(x + 30 * w, y, 16, 9, 5), f = clamp((n - 0.42) * 2.6) ** 1.6;
    let c = mix(C[0], C[1], f); if (f > 0.55) c = mix(C[1], C[2], (f - 0.55) * 1.3);
    const s = hash(Math.floor(x), Math.floor(y), 8); if (s > 0.9965) c = mix(C[2], WHITE, (s - 0.9965) * 240);
    if (d < 9) c = mix(C[2], c, clamp(d / 9)); if (d < 1.3) c = mix(WHITE, C[3], clamp(d / 1.3) * 0.8);
    p.blendPx(sx, sy, c, 0.97);
  });
}
