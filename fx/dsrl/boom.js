// 보스 격파: 가운데 큰 불덩이에 이어 둘레 여섯 자리에서 차례로 터지는 불덩이, 충격파 두 겹, 사방으로 튀는 불티.
// 불덩이는 뭉게뭉게 부풀었다가 안에서부터 뜯기며 식는다. 망점·연기 없이 또렷한 색 띠, 끝은 진짜 알파. 2배 밀도.
import { fit, ease, rand, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL boom", desc: "Boss kill: a huge billowing fireball, six staggered ones around it tearing open as they cool, two shock rings, a spray of tapered sparks.",
  tags: ["dsrl", "explosion", "one-shot"], size: [304, 304], origin: [152, 152], density: 2, duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a1a", "#7a1626", "#d8342c", "#ff8a2a", "#ffd24a", "#fff3b0", "#ffffff"], seed: 9 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn((x + 0.5) / 2, (y + 0.5) / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, s) => {
  const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v);
  return (hash(i, j, s) * (1 - a) + hash(i + 1, j, s) * a) * (1 - b) + (hash(i, j + 1, s) * (1 - a) + hash(i + 1, j + 1, s) * a) * b;
};
// 불덩이 한 점의 세기(0 이하면 비어 있다). q 0→1: 뭉게뭉게 부풀었다가 안에서부터 뜯기며 식는다
const fire = (dx, dy, R, q, s) => {
  const r = R * (0.5 + 0.5 * ease.outCubic(Math.min(1, q / 0.22)) + 0.12 * q), d = Math.hypot(dx, dy);
  if (d > r * 1.4) return 0;
  const g = 2.6 / r, z = 1 - 0.25 * q, n = nz(dx * g * z + s * 9, dy * g * z + s * 5, s) * 0.62 + nz(dx * g * 2.3 * z + s, dy * g * 2.3 * z, s + 1) * 0.38;
  const f = 1 - d / r + (n - 0.5) * (0.35 + 0.95 * q) - Math.max(0, (q - 0.18) / 0.82) ** 1.25 * 0.95;
  return f <= 0 ? 0 : f * 1.05 + (1 - q) ** 1.5 * 0.32;
};
// 고리: 바깥 가장자리가 또렷하고 안쪽으로 풀리는 충격파
const wave = (r, rr, w, u) => { const e = rr - r; return e < -0.5 || e > w ? 0 : (e < 0.6 ? 1 : (1 - (e - 0.6) / w) ** 2 * 0.55) * Math.min(1, 1.5 - u * 1.5); };
const tone = (C, I) => I > 0.8 ? WHITE : I > 0.62 ? C[5] : I > 0.45 ? C[4] : I > 0.29 ? C[3] : I > 0.15 ? C[2] : C[1];
// 튀는 불티: 길이가 제각각인 가는 빛줄기. 머리가 희고 꼬리로 가늘어진다
function sparks(p, C, n, k, r0, r1, len, seed) {
  if (k <= 0 || k >= 1) return;
  for (let i = 0; i < n; i++) {
    const a = (i + (rand(i, seed) - 0.5) * 0.8) / n * TAU, v = 0.55 + 0.45 * rand(i, seed, 2), h = (r0 + (r1 - r0) * v * ease.outCubic(k)) * 2, L = len * v * (1 - k) * 2 + 2, m = Math.ceil(L);
    for (let j = 0; j < m; j++) {
      const q = j / m, d = h - j, x = Math.cos(a) * d, y = Math.sin(a) * d + 6 * k * k, al = (1 - q) * Math.min(1, (1 - k) * 2.4), c = q < 0.25 ? WHITE : q < 0.6 ? C[5] : C[4];
      p.blend(x, y, c, al); if (q < 0.4) p.blend(x - Math.sin(a), y + Math.cos(a), c, al * 0.6);
    }
  }
}
// 불덩이: [x, y, 시작, 최대 반지름, 수명, 씨앗]. 가운데 하나, 둘레 여섯은 육각형 자리에 차례로
const BLASTS = [[0, 0, 0, 27, 0.75, 2]];
for (let i = 0; i < 6; i++) {
  const a = -Math.PI / 2 + (i * Math.PI * 2) / 6, d = i % 2 ? 30 : 24;
  BLASTS.push([Math.cos(a) * d, Math.sin(a) * d, 0.08 + [0, 3, 1, 4, 2, 5][i] * 0.07, i % 2 ? 13 : 16, 0.55, i + 4]);
}
export function draw(p, t, o) {
  const C = fit(o.palette, 7);
  if (t >= meta.duration * 0.97) return;
  sparks(p, C, 22, t / 0.75, 10, 74, 22, 9); sparks(p, C, 14, (t - 0.18) / 0.8, 8, 58, 14, 12);
  const live = BLASTS.map((b) => [...b, (t - b[2]) / b[4]]).filter((b) => b[6] >= 0 && b[6] < 1);
  const W = [[0, 0.55, 66, 12], [0.16, 0.65, 50, 8]].map(([d, L, R, w]) => { const u = (t - d) / L; return u < 0 || u >= 1 ? null : [6 + R * ease.outExpo(u), w * (1 - u) + 1.5, u]; }).filter(Boolean);
  paint(p, -76, -76, 76, 76, (x, y) => {
    const r = Math.hypot(x, y);
    if (t < 0.06 && r < 30 * (1 - t / 0.06) + 10) return [WHITE, 1];
    let I = 0;
    for (const b of live) I = Math.max(I, fire(x - b[0], y - b[1], b[3], b[6], b[5]));
    if (I > 0) return [tone(C, I), I < 0.08 ? 0.6 : 1];
    let a = 0, c = C[5];
    for (const [rr, w, u] of W) { const v = wave(r, rr, w, u); if (v > a) { a = v; c = u < 0.2 ? WHITE : u < 0.6 ? C[5] : C[4]; } }
    if (a > 0.02) return [c, a];
  });
}
