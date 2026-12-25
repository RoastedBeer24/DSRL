// 여우불: 푸른 혼불. 둥근 심 둘레로 불꽃이 갈래져 말려 오르고 끝이 살랑인다. 2배 밀도. 이음매 없는 반복.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL foxfire", desc: "A blue fox spirit flame: white-hot heart, licking tongues curling upward, tip swaying, embers lifting off. Seamless loop.",
  tags: ["dsrl", "fire", "loop"], size: [32, 48], origin: [16, 34], duration: 0.6, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#16246a", "#2a5ad8", "#54b0ff", "#b4ecff", "#ffffff"] },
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
  p.each(-16, -35, 16, 14, (x, y, sx, sy) => {
    const up = clamp(-y / 29), sway = Math.sin(k * TAU - up * 3.4) * 4.2 * up * up;
    // 겉이 갈래갈래 찢기며 위로 말려 오르는 불꽃
    const n = nz(y / 7 + k * 6, x / 5 + 40, 6, 3) * 0.6 + nz(y / 3.5 + k * 12, x / 3 + 9, 12, 4) * 0.4;
    const w = y >= 0 ? Math.sqrt(Math.max(0, 100 - y * y)) : 10 * Math.pow(Math.max(0, 1 - up), 1.05) * (1 + 0.35 * Math.sin(up * Math.PI));
    if (w <= 0.2) return;
    const e = Math.abs(x - sway) / w + (n - 0.5) * (0.35 + 1.1 * up);
    if (e > 1.12) return;
    const I = (1 - e) * (1.15 - 0.65 * up) + (n - 0.45) * 0.25;
    if (e > 0.94) { p.blendPx(sx, sy, C[1], clamp((1.12 - e) / 0.18) * 0.8); return; }
    p.blendPx(sx, sy, heat(C, 0.2 + I * 0.86), 1);
  });
  // 떨어져 나와 위로 사라지는 불티
  for (let i = 0; i < 5; i++) {
    const u = (k + rand(i, 3)) % 1, x = (rand(i, 2, 3) - 0.5) * 19.0 + Math.sin(u * 5 + i) * 1.5, y = -10.1 - u * 20.9, a = Math.sin(u * Math.PI);
    p.blend(x, y, C[3], a); if (u < 0.5) p.blend(x + 1, y, C[2], a * 0.7), p.blend(x, y + 1, C[2], a * 0.7);
  }
}
