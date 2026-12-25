// 리라의 진주(반복): 둥근 진주 한 알. 흰 몸에 분홍·청록 무지개 광택이 돌고, 왼쪽 위에 흰 반사점, 테두리는 연보라.
import { fit, WHITE, TAU, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra pearl", desc: "A round pearl: a creamy white body with a pink and cyan sheen sweeping round it, a white glint top-left and a soft lilac rim.",
  tags: ["dsrl", "projectile", "loop"],
  size: [28, 28], density: 2, origin: [14, 14], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#8a7ac8", "#f0e6ff", "#ff9ad2", "#8af0ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = t / meta.duration, R = 3.6;
  p.each(-5, -5, 5, 5, (x, y, px, py) => {
    const xx = x + 0.5, yy = y + 0.5, d = Math.hypot(xx, yy);
    if (d > R) return;
    if (d > R - 0.9) { p.blendPx(px, py, C[0], 1); return; }
    const a = Math.atan2(yy, xx), sh = Math.sin(a * 2 - ph * TAU);
    let c = C[1];
    if (sh > 0.55) c = mix(C[1], C[2], 0.55); else if (sh < -0.55) c = mix(C[1], C[3], 0.55);
    if (Math.hypot(xx + 1.2, yy + 1.2) < 1.0) c = WHITE;
    p.blendPx(px, py, c, 1);
  });
}
