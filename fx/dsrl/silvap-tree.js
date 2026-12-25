// 세계수의 줄기(실바 버스트): 밑동에서 뿌리가 갈라지고, 껍질이 비틀려 오르며 결 사이로 수액빛이 새어 나온다. 위에서 가지가 벌어진다.
// 밑동 가운데가 기준점. 뒤에 깔리는 그림이라 어둡게 둔다. 2배 밀도, 한 장.
import { fit, clamp, mix, rand } from "../../core/index.js";
export const meta = {
  name: "DSRL silva world tree trunk", desc: "World tree trunk: flaring roots, twisting bark ridges with sap light glowing in the furrows, limbs opening at the top.",
  tags: ["dsrl", "nature"], size: [560, 800], origin: [280, 780], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#120b08", "#241509", "#3d2612", "#5e3e1e", "#86602e", "#a8e05c", "#f0ffc0"] },
};
const hash = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (x, y, s) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v); return (hash(i, j, s) * (1 - a) + hash(i + 1, j, s) * a) * (1 - b) + (hash(i, j + 1, s) * (1 - a) + hash(i + 1, j + 1, s) * a) * b; };
export function draw(p, t, o) {
  const C = fit(o.palette, 7);
  // 굵은 획 하나: 껍질 결을 입힌 휘어진 기둥. pts 는 [x, y], w 는 양 끝 반폭
  const limb = (pts, w0, w1, seed, sap) => {
    const N = 90, P = [];
    for (let i = 0; i <= N; i++) { const u = i / N, a = (1 - u) * (1 - u), b = 2 * u * (1 - u), c = u * u; P.push([a * pts[0][0] + b * pts[1][0] + c * pts[2][0], a * pts[0][1] + b * pts[1][1] + c * pts[2][1]]); }
    const xs = P.map((q) => q[0]), ys = P.map((q) => q[1]), m = Math.max(w0, w1) + 6;
    p.each(Math.max(-280, Math.min(...xs) - m), Math.max(-780, Math.min(...ys) - m), Math.min(280, Math.max(...xs) + m), Math.min(20, Math.max(...ys) + m), (x, y, sx, sy) => {
      let bd = 1e9, bi = 0; for (let i = 0; i <= N; i++) { const d = (x - P[i][0]) ** 2 + (y - P[i][1]) ** 2; if (d < bd) { bd = d; bi = i; } }
      const u = bi / N, q0 = P[Math.max(0, bi - 1)], q1 = P[Math.min(N, bi + 1)], tx = q1[0] - q0[0], ty = q1[1] - q0[1], L = Math.hypot(tx, ty) || 1, e = ((x - P[bi][0]) * ty - (y - P[bi][1]) * tx) / L;
      const w = w0 + (w1 - w0) * u ** 0.7 + (nz(u * 26, 3, seed) - 0.5) * 5 * Math.min(1, w0 / 16), v = e / w;
      if (Math.abs(v) > 1 || Math.sqrt(bd) > w + 1) return;
      bark(sx, sy, v, u * Math.hypot(pts[2][0] - pts[0][0], pts[2][1] - pts[0][1]) / 26 + seed * 3, seed, sap * (1 - u));
    });
  };
  const bark = (sx, sy, v, along, seed, sap) => {
    const tw = v * 3.2 + along * 0.55, r = nz(tw * 2 + 40, along * 0.55 + 20, seed) * 0.65 + nz(tw * 5 + 60, along * 1.5 + 9, seed + 1) * 0.35, sh = 0.62 - v * 0.42 - Math.abs(v) ** 4 * 0.5;
    const rid = Math.abs(r - 0.5) * 2;                                         // 0 이면 고랑
    if (Math.abs(v) > 0.94) { p.blendPx(sx, sy, C[0], 1); return; }
    if (rid < 0.07 && sap > 0.12 && Math.abs(v) < 0.75) { p.blendPx(sx, sy, rid < 0.028 && sap > 0.4 ? C[6] : mix(C[5], C[2], 1 - Math.min(1, sap * 1.5)), 1); return; }
    const k = sh * 0.75 + (r - 0.5) * 0.7 + 0.12; p.blendPx(sx, sy, rid < 0.13 ? C[1] : k > 0.72 ? C[4] : k > 0.5 ? C[3] : k > 0.28 ? C[2] : C[1], 1);
  };
  // 뒤쪽 가지와 뿌리 → 줄기 → 앞쪽 뿌리
  for (const [s, y0, x1, y1, w] of [[-1, -560, 215, -742, 13], [1, -575, 225, -728, 13], [-1, -610, 130, -772, 11], [1, -600, 120, -775, 11], [-1, -520, 262, -640, 10], [1, -530, 266, -622, 10]])
    limb([[s * 6, y0], [s * x1 * 0.45, y0 - 60], [s * x1, y1]], w, 3, 20 + x1 + s, 0.3);
  for (const [s, x1, y1, w] of [[-1, 262, 6, 15], [1, 258, 2, 15], [-1, 190, 14, 16], [1, 200, 14, 16]]) limb([[s * 26, -70], [s * 70, -8], [s * x1, y1]], w, 3, 50 + x1 + s, 0.7);
  p.each(-120, -778, 120, 20, (x, y, sx, sy) => {
    const u = clamp(-y / 690), cx = Math.sin(u * 3.2 + 0.4) * 17 * u, w = 60 * Math.exp(-u * 7) + 42 - 24 * u - 20 * Math.max(0, u - 0.86) / 0.14 + (nz(y / 22, x > cx ? 2 : 9, 5) - 0.5) * 7, v = (x - cx) / w;
    if (Math.abs(v) <= 1) bark(sx, sy, v, y / 26, 5, 1.1 - u * 0.7);
  });
  for (const [s, x1, w] of [[-1, 110, 15], [1, 125, 15]]) limb([[s * 20, -56], [s * 48, 2], [s * x1, 16]], w, 4, 80 + x1, 0.8);
}
