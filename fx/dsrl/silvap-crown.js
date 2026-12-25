// 세계수의 잎 덩어리 셋: 잎사귀 무리가 겹겹이 쌓이고 왼쪽 위에서 빛을 받는다. 뒤에 깔리는 그림이라 어두운 초록. 2배 밀도.
import { fit, rand, clamp, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL silva world tree crown", desc: "Three leaf masses for the world tree: layered leaves lit from the upper left.",
  tags: ["dsrl", "nature"], size: [144, 128], origin: [72, 64], duration: 0.3, loop: true, fps: 10, bg: "dark", density: 2,
  options: { palette: ["#0a1c0e", "#123216", "#1e5222", "#357a2c", "#6cb23e", "#c2ea78"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 6), f = Math.min(2, Math.floor(t * 10 + 0.01));
  const leaf = (x, y, a, L, c, hi) => p.each(x - L, y - L, x + L, y + L, (px, py, sx, sy) => {
    const u = ((px - x) * Math.cos(a) + (py - y) * Math.sin(a)) / L, v = (-(px - x) * Math.sin(a) + (py - y) * Math.cos(a)) / L, w = 0.42 * (1 - u * u);
    if (Math.abs(u) < 1 && Math.abs(v) < w) p.blendPx(sx, sy, Math.abs(v) < 0.09 ? hi : c, 1);
  });
  const N = 330;
  for (let i = 0; i < N; i++) {
    const k = i / N, a = rand(i, 1, f) * TAU, r = Math.sqrt(rand(i, 2, f)) * (1 - 0.32 * k), lump = 1 + 0.12 * Math.sin(a * 5 + f * 2), x = Math.cos(a) * 58 * r * lump - 9 * k, y = Math.sin(a) * 48 * r * lump - 9 * k;
    const lit = clamp(k * 0.75 + (-x / 58 * 0.18 - y / 48 * 0.3) + (rand(i, 4, f) - 0.5) * 0.25), ci = Math.min(4, Math.floor(lit * 5.4));
    leaf(x, y, a + (rand(i, 3, f) - 0.5) * 1.6 + 0.4, 5 + 3.5 * rand(i, 5, f), C[ci], C[Math.min(5, ci + 1)]);
  }
}
