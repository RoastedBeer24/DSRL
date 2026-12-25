// 루카의 새끼 용이 뿜는 불길 한 덩이: 앞이 뭉툭하고 뒤가 거칠게 찢긴다. 오른쪽이 진행 방향. 2배 밀도.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL luka flame", desc: "A blunt gout of dragon fire, bright at the head and ragged behind, flying right.",
  tags: ["dsrl", "fire", "loop"], size: [44, 28], origin: [28, 14], duration: 0.3, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#7a1c08", "#e0500e", "#ffa02a", "#ffe486", "#ffffff"] },
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
// 부드러운 얼룩. gx 방향은 n 칸마다 되풀이되어, 한 바퀴 동안 n 칸을 흘리면 이음매가 없다
const nz = (gx, gy, n, s) => {
  const i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => hash(((a % n) + n) % n, b, s);
  return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv;
};
const heat = (C, k) => { const q = clamp(k) * (C.length - 1), i = Math.min(C.length - 2, Math.floor(q)); return mix(C[i], C[i + 1], Math.round((q - i) * 3) / 3); };
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-28, -14, 13, 14, (x, y, sx, sy) => {
    const bk = clamp(-x / 28), cy = Math.sin(k * TAU - bk * 4) * 4.0 * bk;
    const n = nz(x / 7 + k * 6, y / 4 + 30, 6, 11) * 0.6 + nz(x / 3.5 + k * 12, y / 2.5 + 11, 12, 12) * 0.4;
    const w = x >= 0 ? Math.sqrt(Math.max(0, 100 - x * x)) : 10 * Math.pow(Math.max(0, 1 - bk), 0.9);
    if (w <= 0.2) return;
    const e = Math.abs(y - cy) / w + (n - 0.5) * (0.12 + 2.0 * bk);
    if (e > 1.12) return;
    if (e > 0.94) { p.blendPx(sx, sy, C[1], clamp((1.12 - e) / 0.18) * 0.85 * (1 - bk * 0.5)); return; }
    p.blendPx(sx, sy, heat(C, 0.16 + (1 - e) * (1.0 - 0.7 * bk) + (n - 0.45) * 0.3), Math.min(1, (1 - bk) * 2.2));
  });
}
