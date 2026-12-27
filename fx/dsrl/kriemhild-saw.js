// 톱날 검기: 앞(+x)으로 날아가는 가늘고 날카로운 초승달. 매끈한 흰 날 앞에 잘고 뾰족한 톱니만 돋아 날을 따라 흐르고, 뒤에는 짧은 붉은 잔광. 반복. 높이 약 44.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL kriemhild saw wave", desc: "A thin razor crescent flying right: a smooth white-hot blade with fine shark teeth racing along its leading edge and a short crimson afterglow.",
  tags: ["dsrl", "dragon", "projectile", "loop"], size: [80, 104], density: 2, origin: [48, 52], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a0614", "#c0143e", "#ff3a5c", "#ffb0bc", "#ffffff"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, N = 12;
  p.each(-23, -25, 15, 25, (x, y, sx, sy) => {
    const v = y / 22.5; if (Math.abs(v) >= 1) return;
    const env = 1 - v * v, edge = 8 - 24 * v * v, th = 4.6 * env ** 0.8, e = edge - x;      // e: 날에서 뒤로 잰 거리
    if (e < 0) {
      const q0 = ((y + 24) / 48) * N + k, q = q0 - Math.floor(q0);
      const h = 4.4 * env ** 0.7 * (q < 0.8 ? q / 0.8 : (1 - q) / 0.2);                        // 한쪽으로 누운 상어 이빨
      if (-e < h) p.blendPx(sx, sy, -e < h * 0.45 ? C[3] : C[2], 1);
      else if (-e < h + 1.2) p.blendPx(sx, sy, C[1], 0.4 * env);
      return;
    }
    if (e < th * 0.5) { p.blendPx(sx, sy, C[4], 1); return; }
    if (e < th) { p.blendPx(sx, sy, C[3], 0.95); return; }
    const L = 1.5 + 11 * env, r = (e - th) / L;                                                // 매끈하게 꺼지는 잔광
    if (r < 1) p.blendPx(sx, sy, r < 0.3 ? C[2] : C[1], (1 - r) ** 1.7 * 0.85);
  });
}
