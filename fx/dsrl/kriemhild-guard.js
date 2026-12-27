// 사슬 방패: 앞(위)을 막는 부채꼴 호. 가시 돋은 사슬 고리가 호를 따라 빠르게 흐르고 안쪽에 진홍 막이 깔린다. 반복. 원점은 기체, 바깥 반지름 31, 반각 1.15.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild guard", desc: "A frontal arc of racing thorned chain, black iron links edged in crimson light, a translucent red membrane inside.",
  tags: ["dsrl", "dragon", "shield", "loop"], size: [152, 112], density: 2, origin: [76, 88], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a0810", "#8a1030", "#ff3a5c", "#ffb0bc", "#ffffff"] },
};
const HALF = 1.15, R = 29, N = 11;
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-37, -43, 37, 3, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(x, -y); if (Math.abs(a) > HALF + 0.06 || d < 12) return;
    const end = clamp((HALF + 0.06 - Math.abs(a)) / 0.35), u = ((a + HALF) / (2 * HALF)) * N - k, q = u - Math.floor(u), odd = Math.floor(u + 1000) % 2;
    // 가시: 고리마다 바깥으로 하나
    const th = 7.5 * end * Math.max(0, 1 - Math.abs(q - 0.5 - (d - R) * 0.03) * 5);
    if (d > R + 1.5 && d < R + 2 + th) { p.blendPx(sx, sy, d > R + th * 0.7 ? C[4] : C[3], end); return; }
    const lx = (q - 0.5) * 2, ly = (d - R) / 3.4, e = Math.hypot(lx, ly);           // 고리
    if (Math.abs(d - R) < 3.6) {
      if (e < 1.02 && e > 0.5) { p.blendPx(sx, sy, e > 0.88 ? C[2] : ly > 0.1 ? C[3] : C[0], end); return; }
      p.blendPx(sx, sy, C[2], 0.75 * end); return;
    }
    if (d > R) { const g = 1 - (d - R - 3.6) / 4; if (g > 0) p.blendPx(sx, sy, C[2], g * 0.4 * end); return; }
    const m = clamp((d - 12) / (R - 15)); p.blendPx(sx, sy, C[2], m * m * 0.42 * end);
  });
}
