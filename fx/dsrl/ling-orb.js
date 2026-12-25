// 링링의 혼불: 비췻빛 넋불. 심이 말갛고 꼬리가 길게 갈라진다. 2배 밀도. 이음매 없는 반복.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL ling orb", desc: "A jade-green ghost flame with a pale heart and a long parting tail. Seamless loop.",
  tags: ["dsrl", "fire", "loop"], size: [24, 32], origin: [12, 22], duration: 0.5, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#0c3a34", "#1a8a6a", "#4ae0a8", "#b8ffe0", "#ffffff"] },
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
  p.each(-12, -25, 12, 11, (x, y, sx, sy) => {
    const up = clamp(-y / 19), sway = Math.sin(k * TAU - up * 3.4) * 2.9 * up * up;
    // 겉이 갈래갈래 찢기며 위로 말려 오르는 불꽃
    const n = nz(y / 7 + k * 6, x / 5 + 40, 6, 8) * 0.6 + nz(y / 3.5 + k * 12, x / 3 + 9, 12, 9) * 0.4;
    const w = y >= 0 ? Math.sqrt(Math.max(0, 49 - y * y)) : 7 * Math.pow(Math.max(0, 1 - up), 1.05) * (1 + 0.35 * Math.sin(up * Math.PI));
    if (w <= 0.2) return;
    const e = Math.abs(x - sway) / w + (n - 0.5) * (0.35 + 1.1 * up);
    if (e > 1.12) return;
    const I = (1 - e) * (1.15 - 0.65 * up) + (n - 0.45) * 0.25;
    if (e > 0.94) { p.blendPx(sx, sy, C[1], clamp((1.12 - e) / 0.18) * 0.8); return; }
    p.blendPx(sx, sy, heat(C, 0.2 + I * 0.86), 1);
  });
  // 떨어져 나와 위로 사라지는 불티
  for (let i = 0; i < 5; i++) {
    const u = (k + rand(i, 8)) % 1, x = (rand(i, 2, 8) - 0.5) * 13.3 + Math.sin(u * 5 + i) * 1.5, y = -6.6 - u * 13.7, a = Math.sin(u * Math.PI);
    p.blend(x, y, C[3], a); if (u < 0.5) p.blend(x + 1, y, C[2], a * 0.7), p.blend(x, y + 1, C[2], a * 0.7);
  }
}
