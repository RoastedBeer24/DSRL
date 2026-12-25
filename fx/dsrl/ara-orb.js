// 아라 불꽃 구슬: 해태가 뱉은 둥근 불 구슬. 오른쪽이 진행 방향. 알 속에서 불이 소용돌이치고 뒤로 불꼬리가 갈라진다. 2배 밀도.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL ara orb", desc: "A round crimson-gold fire bead, fire swirling inside it, with a parted flame tail streaming behind.",
  tags: ["dsrl", "fire", "loop"], size: [40, 24], origin: [26, 12], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#6a0c14", "#d0301a", "#ff8436", "#ffdc8c", "#ffffff"] },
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
  p.each(-26, -12, 13, 12, (x, y, sx, sy) => {
    const bk = clamp(-x / 26), cy = Math.sin(k * TAU - bk * 4) * 3.2 * bk;
    const n = nz(x / 7 + k * 6, y / 4 + 30, 6, 5) * 0.6 + nz(x / 3.5 + k * 12, y / 2.5 + 11, 12, 6) * 0.4;
    const w = x >= 0 ? Math.sqrt(Math.max(0, 64 - x * x)) : 8 * Math.pow(Math.max(0, 1 - bk), 0.9);
    if (w <= 0.2) return;
    const e = Math.abs(y - cy) / w + (n - 0.5) * (0.12 + 1.5 * bk);
    if (e > 1.12) return;
    if (e > 0.94) { p.blendPx(sx, sy, C[1], clamp((1.12 - e) / 0.18) * 0.85 * (1 - bk * 0.5)); return; }
    p.blendPx(sx, sy, heat(C, 0.16 + (1 - e) * (1.0 - 0.7 * bk) + (n - 0.45) * 0.3), Math.min(1, (1 - bk) * 2.2));
  });
  // 알 속의 소용돌이와 윗면의 빛
  p.each(-8, -8, 8, 8, (x, y, sx, sy) => {
    const r = Math.hypot(x, y); if (r > 7.4) return;
    const s = Math.sin(Math.atan2(y, x) * 2 + r * 0.85 - k * TAU * 2);
    if (r > 2.6 && s > 0.35) p.blendPx(sx, sy, C[2], 0.75); else if (r > 5.8) p.blendPx(sx, sy, C[1], 0.6);
    if (Math.hypot(x - 2, y + 3) < 1.9) p.blendPx(sx, sy, WHITE, 0.95);
  });
}
