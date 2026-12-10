// FA-01 총구 섬광: 빔이 나오는 자리에서 계속 번쩍이는 불꽃. 빔은 위로 나간다. 회전시키지 않는다.
import { fit, TAU, WHITE, cycle } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 muzzle", desc: "A flickering muzzle flare at the root of an upward beam: a hot core, side flares and stray sparks.",
  tags: ["dsrl", "muzzle", "loop"],
  size: [32, 20], origin: [16, 13], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, ph = k * TAU;
  const f = Math.floor(k * 6) % 6, fl = [1, 0.7, 0.9, 0.6, 1, 0.75][f];
  // 옆으로 퍼지는 불꽃
  p.shade(-15, -10, 15, 6, (x, y, out) => {
    const ax = Math.abs(x);
    const rx = 13 * fl, hy = (y < 0 ? 7 : 4) * (1 - (ax / rx) ** 0.7);
    if (ax > rx || Math.abs(y) > hy) return;
    const d = Math.abs(y) / Math.max(0.5, hy) * 0.6 + ax / rx * 0.6;
    if (d < 0.28) return WHITE;
    if (d < 0.5) return C[3];
    if (d < 0.75) return C[2];
    out.a = 0.8; return C[1];
  });
  // 튀는 불티
  cycle(t, meta.duration, 5, o.seed, 0.2, (age, L, g) => {
    const s = g.next() < 0.5 ? -1 : 1, v = 30 + g.next() * 40, up = g.next() * 25, q = age / L;
    p.px(s * Math.min(14, 5 + v * age), 2 - up * age + 30 * age * age, q < 0.5 ? C[3] : C[1]);
  });
  p.glow(0, -1, 10, C[2], 0.5 * fl);
}
