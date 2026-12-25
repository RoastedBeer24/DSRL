// 종지기 소녀의 시계판: 몸 둘레에 서는 금빛 테. 속은 비워 보스가 가려지지 않는다. 바늘은 게임이 그린다.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL bell-dial", desc: "Golden clock rim: double ring with twelve wedge marks, diamonds at the quarters. Hollow middle.",
  tags: ["dsrl", "boss"], size: [144, 144], origin: [72, 72], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#7a4a14", "#c8882c", "#f0c060", "#ffe9a8", "#fffbe8"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), T = Math.PI * 2;
  p.each(-36, -36, 36, 36, (X, Y, sx, sy) => {
    const r = Math.hypot(X, Y), a = Math.atan2(Y, X), R = 30;
    const lit = 0.5 - 0.5 * Math.sin(a + 0.7);
    let c = null, al = 0; const put = (cc, k) => { if (k > 0.02) { c = cc; al = Math.max(al, clamp(k)); } };
    put(C[1], 0.5 * clamp(1 - Math.abs(r - (R - 2)) / 2.2));
    put(lit > 0.72 ? C[4] : lit > 0.4 ? C[3] : C[2], clamp(1.6 - Math.abs(r - R) * 1.5));
    put(C[2], 0.55 * clamp(1.3 - Math.abs(r - (R - 5)) * 2));
    const n = Math.round(a / T * 12), da = a - n * T / 12, q = ((n % 3) + 3) % 3 === 0;
    const u = r * Math.cos(da) - (R - 2.5), v = r * Math.sin(da);
    if (q) put(C[4], clamp(2.6 - (Math.abs(u + 1) * 0.75 + Math.abs(v) * 1.5))); else put(C[3], clamp(1.4 - Math.abs(v) * 1.8) * clamp(2.2 - Math.abs(u)));
    const m = Math.round(a / T * 60), dm = a - m * T / 60; put(C[2], 0.6 * clamp(1 - Math.abs(r * Math.sin(dm)) * 2.4) * clamp(1.4 - Math.abs(r - (R - 1.6)) * 1.4));
    if (al > 0.02) p.blendPx(sx, sy, c, al);
  });
}
