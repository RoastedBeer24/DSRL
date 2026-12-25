// 폐허 도시: 총구 섬광 (드론이 조준 사격할 때, FA-00 이 조준 부채를 쏠 때). 오른쪽을 본다.
// 첫 두 프레임에 하얀 심지와 세 갈래 가시(앞쪽 길게, 양옆 짧게), 작은 육각 고리가 번지고, 불티 두셋. 0.22초.
// 색은 팔레트(어두운 → 밝은). 기본은 청록, 붉은 변형이 있다.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL scifi muzzle", desc: "A compact muzzle flash facing right: a white core with three spikes (long forward, short to the sides), a small hexagon ring, a couple of sparks.",
  tags: ["dsrl", "scifi", "one-shot"],
  size: [80, 60], density: 2, origin: [22, 30], duration: 0.22, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06222a", "#107a8a", "#4ae8ff", "#b0f8ff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.95) return;
  const R = new Rng(o.seed);
  const f = Math.max(0, 1 - t / 0.1);
  if (f > 0) {
    // 가시: 방향별 길이
    for (const [a, L] of [[0, 18], [1.05, 6], [-1.05, 6]]) {
      const n = L * (0.5 + 0.5 * f), ca = Math.cos(a), sa = Math.sin(a);
      for (let d = 0; d <= n; d += 0.5) {
        const q = d / n, w = (1 - q) * 1.6 * f;
        p.blend(ca * d, sa * d, q < 0.4 ? WHITE : q < 0.75 ? C[3] : C[2], 1);
        if (w > 0.6) { p.blend(ca * d - sa, sa * d + ca, C[3], 0.6 * f); p.blend(ca * d + sa, sa * d - ca, C[3], 0.6 * f); }
      }
    }
    p.disc(0, 0, 1.5 + 2 * f, WHITE, 1);
  }
  // 육각 고리
  const u = Math.min(1, t / 0.18), rr = 2 + 7 * ease.outExpo(u);
  if (u < 1) p.each(-rr - 2, -rr - 2, rr + 2, rr + 2, (x, y, sx, sy) => {
    // 육각형 거리 (꼭짓점이 오른쪽)
    const ax = Math.abs(x), ay = Math.abs(y), hd = Math.max(ax * 0.866 + ay * 0.5, ay);
    const e = Math.abs(hd - rr * 0.866);
    if (e < 0.9) p.blendPx(sx, sy, u < 0.3 ? WHITE : C[2], 0.8 * (1 - u) * (1 - e / 0.9));
  });
  for (let i = 0; i < 3; i++) {
    const a = R.range(-0.6, 0.6), v = R.range(12, 18), s = Math.min(1, k / R.range(0.6, 0.9));
    if (s >= 1) continue;
    const d = 4 + v * ease.outQuart(s);
    p.blend(Math.cos(a) * d, Math.sin(a) * d, s < 0.3 ? WHITE : C[3], 1 - s);
  }
}
