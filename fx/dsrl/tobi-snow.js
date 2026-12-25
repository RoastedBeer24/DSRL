// 토비 눈뭉치 편지: 편지를 넣어 꼭꼭 뭉친 눈덩이. 오른쪽이 진행 방향. 눌린 결과 하늘빛 그늘, 붉은 봉인, 뒤로 눈가루가 날린다. 2배 밀도.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL tobi snow letter", desc: "A packed snowball with soft blue shading, dimples, a red wax seal, and a twinkling trail of powder snow.",
  tags: ["dsrl", "fire", "loop"], size: [36, 24], origin: [22, 12], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#4a78b8", "#8ec2f0", "#cfeaff", "#ffffff", "#ff4a5e"] },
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
  // 눈가루
  for (let i = 0; i < 16; i++) {
    const u = (k * (1 + (i % 2)) + rand(i, 1)) % 1, x = -5 - u * 16, y = (rand(i, 2) - 0.5) * (15 - u * 7), a = 1 - u;
    p.blend(x, y, i % 3 ? C[2] : C[3], a); if (i % 3 === 0) { p.blend(x - 1, y, C[1], a * 0.7); p.blend(x, y - 1, C[1], a * 0.7); p.blend(x + 1, y, C[1], a * 0.7); p.blend(x, y + 1, C[1], a * 0.7); }
  }
  p.each(-10, -10, 10, 10, (x, y, sx, sy) => {
    const th = Math.atan2(y, x), r = Math.hypot(x, y), R = 8.4 + 0.45 * Math.sin(th * 5 + 1) + 0.3 * Math.sin(th * 9);
    if (r > R) return;
    const nx = x / R, ny = y / R, l = clamp(0.62 + 0.42 * (nx * 0.5 - ny * 0.75) - 0.3 * r / R + (nz(x / 2.6 + 20, y / 2.6 + 20, 64, 4) - 0.5) * 0.35);
    p.blendPx(sx, sy, r > R - 1 && ny > -0.2 ? C[0] : l > 0.55 ? C[3] : l > 0.36 ? C[2] : C[1], 1);
    // 봉인: 둥근 붉은 밀랍에 밝은 점
    const q = Math.hypot(x + 0.5, y - 1); if (q < 2.7) p.blendPx(sx, sy, q < 1 ? mix(C[4], WHITE, 0.6) : q > 1.9 ? mix(C[4], C[0], 0.35) : C[4], 1);
  });
}
