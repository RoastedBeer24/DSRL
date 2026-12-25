// 토비 큰 눈덩이 (버스트·모은 눈덩이): tobi-snow 를 네 배로 곱게. 편지를 넣어 꼭꼭 뭉친 눈덩이. 오른쪽이 진행 방향. 눌린 결과 하늘빛 그늘, 붉은 봉인, 뒤로 눈가루가 날린다. 2배 밀도.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL tobi big snowball", desc: "A packed snowball with soft blue shading, dimples, a red wax seal, and a twinkling trail of powder snow.",
  tags: ["dsrl", "fire", "loop"], size: [144, 96], origin: [88, 48], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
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
  // 눈가루: 뒤로 날리며 작아지는 부드러운 알갱이
  for (let i = 0; i < 26; i++) {
    const u = (k * (1 + (i % 2)) + rand(i, 1)) % 1, x = -22 - u * 62, y = (rand(i, 2) - 0.5) * (66 - u * 30), r = (1.2 + 2.6 * rand(i, 3)) * (1 - u * 0.6);
    p.each(x - r - 1, y - r - 1, x + r + 1, y + r + 1, (X, Y, sx, sy) => { const d = r - Math.hypot(X - x, Y - y); if (d > -0.6) p.blendPx(sx, sy, d > r * 0.45 ? C[3] : C[2], clamp(d + 0.6) * (1 - u)); });
  }
  p.each(-40, -40, 40, 40, (X, Y, sx, sy) => {
    const x = X / 4, y = Y / 4, th = Math.atan2(y, x), r = Math.hypot(x, y), R = 8.4 + 0.45 * Math.sin(th * 5 + 1) + 0.3 * Math.sin(th * 9) + 0.12 * Math.sin(th * 23);
    if (r > R + 0.15) return;
    const nx = x / R, ny = y / R, dim = (nz(x / 2.6 + 20, y / 2.6 + 20, 64, 4) - 0.5) * 0.35 + (nz(x / 0.9 + 20, y / 0.9 + 20, 64, 6) - 0.5) * 0.16;
    const l = clamp(0.62 + 0.42 * (nx * 0.5 - ny * 0.75) - 0.3 * r / R + dim);
    let c = r > R - 0.45 && ny > -0.2 ? C[0] : l > 0.55 ? C[3] : l > 0.44 ? mix(C[2], C[3], 0.5) : l > 0.34 ? C[2] : l > 0.24 ? mix(C[1], C[2], 0.5) : C[1];
    if (nz(x * 1.7 + 30, y * 1.7 + 30, 64, 9) > 0.86) c = WHITE;
    p.blendPx(sx, sy, c, clamp((R + 0.15 - r) * 5));
    // 붉은 밀랍 봉인: 눌린 가장자리와 접힌 편지 무늬
    const q = Math.hypot(x + 0.5, y - 0.4), Q = 2.9 + 0.16 * Math.sin(Math.atan2(y - 0.4, x + 0.5) * 6);
    if (q < Q) {
      const u = x + 0.5, v = y - 0.4, letter = Math.abs(u) < 1.35 && Math.abs(v) < 0.95 && (Math.abs(Math.abs(u) - 1.2) < 0.17 || Math.abs(Math.abs(v) - 0.8) < 0.17 || Math.abs(v + 0.8 - (1.35 - Math.abs(u)) * 0.75) < 0.17);
      p.blendPx(sx, sy, letter ? mix(C[4], WHITE, 0.75) : q > Q - 0.45 ? mix(C[4], C[0], 0.45) : q > Q - 0.85 && v < 0 ? mix(C[4], WHITE, 0.45) : C[4], clamp((Q - q) * 5));
    }
  });
}
