// 링링 버스트 '혼 폭발': 비췻빛 넋불이 한꺼번에 터진다. 섬광 → 뭉게뭉게 찢기는 혼불 고리 → 소용돌이치며 흩어지는 혼 꼬리 여덟.
// 흰 부분은 처음 몇 프레임의 가운데만 둔다 (눈부심 방지). 2배 밀도.
import { fit, ease, rand, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL ling blast", desc: "A big jade soul explosion: brief center flash, a torn ring of ghost fire, eight spirit tails swirling outward.",
  tags: ["dsrl", "explosion"], size: [224, 224], origin: [112, 112], density: 2, duration: 0.7, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#0c3b3a", "#1a8c7a", "#4fe0b8", "#c8fff0", "#ffffff"], seed: 4 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn((x + 0.5) / 2, (y + 0.5) / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, s) => {
  const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v);
  return (hash(i, j, s) * (1 - a) + hash(i + 1, j, s) * a) * (1 - b) + (hash(i, j + 1, s) * (1 - a) + hash(i + 1, j + 1, s) * a) * b;
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, fade = Math.min(1, (1 - k) * 2), R1 = 8 + 45 * Math.sqrt(k);
  paint(p, -56, -56, 56, 56, (x, y) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    if (d > 55.5) return;
    if (k < 0.25 && d < 11 * (1 - k * 4)) return [d < 6 * (1 - k * 4) ? WHITE : C[3], 1];
    // 혼 꼬리 여덟: 고리 앞에서 휘어 나간다
    const s = ((a - d * 0.028 + k * 1.2) / TAU) * 8, f = Math.abs(s - Math.round(s)) / 8 * TAU * d, h = R1 + 9 * (1 - k), q = (h - d) / (20 * (1 - k * 0.5));
    if (q >= 0 && q <= 1) { const w = 2.6 * Math.sin(Math.PI * q ** 0.5) * (1 - k * 0.6); if (f < w) return [f < w * 0.4 && k < 0.6 ? C[3] : C[2], fade]; }
    // 혼불 고리: 안쪽이 불꽃처럼 찢긴다
    const e = R1 - d; if (e < -0.5) return;
    const n = nz(Math.cos(a) * 4 + 9 + x * 0.05, Math.sin(a) * 4 + 9 + y * 0.05, 3) * 0.6 + nz(x / 4 + 40, y / 4 + 40, 5) * 0.4, w = (15 * (1 - k * 0.55)) * (0.25 + 1.3 * n), I = 1 - e / w;
    if (I > 0) return [I > 0.86 ? C[3] : I > 0.55 ? C[2] : I > 0.2 ? C[1] : C[0], fade * Math.min(1, 0.35 + I)];
  });
}
