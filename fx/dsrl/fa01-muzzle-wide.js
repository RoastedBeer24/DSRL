// FA-01 버스트 포구 섬광: 넓은 빔(폭 48)의 뿌리를 덮는 큰 불꽃. 회전시키지 않는다.
import { fit, TAU, WHITE, cycle } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 muzzle wide", desc: "A large flickering flare at the root of a wide upward beam, with sparks thrown sideways.",
  tags: ["dsrl", "muzzle", "burst", "loop"],
  size: [80, 40], origin: [40, 28], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const f = Math.floor(k * 6) % 6, fl = [1, 0.8, 0.92, 0.74, 1, 0.85][f];
  p.shade(-39, -26, 39, 11, (x, y, out) => {
    const ax = Math.abs(x);
    const rx = 37 * fl, hy = (y < 0 ? 20 : 9) * (1 - (ax / rx) ** 1.5);
    if (ax > rx || Math.abs(y) > hy) return;
    const d = Math.abs(y) / Math.max(0.5, hy) * 0.6 + ax / rx * 0.6;
    if (d < 0.36) return WHITE;
    if (d < 0.55) return C[3];
    if (d < 0.78) return C[2];
    if (d < 0.95) return C[1];
    out.a = 0.6; return C[0];
  });
  cycle(t, meta.duration, 9, o.seed, 0.25, (age, L, g) => {
    const s = g.next() < 0.5 ? -1 : 1, v = 60 + g.next() * 70, up = g.next() * 40, q = age / L;
    p.px(s * Math.min(38, 14 + v * age), 4 - up * age + 40 * age * age, q < 0.5 ? C[3] : C[1]);
  });
  p.glow(0, -3, 24, C[2], 0.5 * fl);
}
