// 거미줄(요괴의 산 구역 환경): 바큇살과 처진 고리에 이슬이 맺혀 반짝인다. 보스의 은실보다 옅고 푸르다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env web", desc: "A pale spider web: spokes with sagging spiral rings and dew drops that glint in turn.",
  tags: ["dsrl", "env", "loop"], size: [152, 152], density: 2, origin: [76, 76], duration: 1.6, loop: true, fps: 10, bg: "dark", options: {},
};
const C = ["#4a5a8a", "#a8bce8", "#eaf2ff"].map(hex), N = 9;
const sp = Array.from({ length: N }, (_, i) => ({ a: i * TAU / N + 0.16 * Math.sin(i * 5.1), r: 34 + 2.4 * Math.sin(i * 3.7) }));
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration;
  p.each(-36, -36, 36, 36, (x, y, sx, sy) => { const d = Math.hypot(x, y) / 35; if (d < 1) p.blendPx(sx, sy, C[0], 0.2 * (1 - d * 0.55)); });
  for (const s of sp) p.line(0, 0, Math.cos(s.a) * s.r, Math.sin(s.a) * s.r, C[1], (u) => 0.95 - 0.35 * u);
  for (let k = 1; k <= 6; k++) for (let i = 0; i < N; i++) {   // 두 바큇살 사이에서 안쪽으로 처진 줄
    const a = sp[i], b = sp[(i + 1) % N], q = (k - 0.35) / 6, ax = Math.cos(a.a) * a.r * q, ay = Math.sin(a.a) * a.r * q, bx = Math.cos(b.a) * b.r * q, by = Math.sin(b.a) * b.r * q;
    const mx = (ax + bx) / 2 * 0.86, my = (ay + by) / 2 * 0.86;
    let X = ax, Y = ay;
    for (let j = 1; j <= 6; j++) { const u = j / 6, nx = (1 - u) ** 2 * ax + 2 * u * (1 - u) * mx + u * u * bx, ny = (1 - u) ** 2 * ay + 2 * u * (1 - u) * my + u * u * by; p.line(X, Y, nx, ny, mix(C[1], C[2], 0.3), 0.72); X = nx; Y = ny; }
    if ((i * 5 + k * 3) % 7 === 0) {   // 이슬
      const g = clamp(Math.sin((ph + (i * 0.37 + k * 0.21)) * TAU)) ** 3;
      p.disc(ax, ay, 1.5, C[1], 1); p.disc(ax - 0.4, ay - 0.4, 0.7 + 0.5 * g, WHITE, 1);
      if (g > 0.3) { p.line(ax - 3 * g, ay, ax + 3 * g, ay, WHITE, g); p.line(ax, ay - 3 * g, ax, ay + 3 * g, WHITE, g); }
    }
  }
}
