// 대검이 지나간 궤적: bulgasari-arc 와 같은 부채꼴을 0.36초에 쓸고, 남은 초승달이 안쪽부터 찢어지며 식는다. 0.7초. 반지름 100.
import { fit, clamp, tileFbm, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";
import { HALF } from "./bulgasari-arc.js";

export const meta = {
  name: "DSRL bulgasari slash", desc: "The molten wake of a greatsword sweep: a huge crescent filling the sector, tearing apart and cooling from the inside.",
  tags: ["dsrl", "dokkaebi", "slash", "one-shot"],
  size: [228, 416], density: 2, origin: [6, 208], duration: 0.7, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#3a0610", "#b0142a", "#ff4636", "#ff9a3a", "#fff6d8"], seed: 9 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), SW = 0.36, f = clamp((t + 0.02) / SW), out = clamp((t - SW * 0.8) / (meta.duration - SW * 0.8)), R = new Rng(o.seed);
  if (out >= 0.97) return;
  const now = -HALF + 2 * HALF * f;
  p.each(-2, -103, 110, 103, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x), back = now - a;
    if (r > 104 || back < 0 || Math.abs(a) > HALF + 0.03) return;
    const age = clamp(back / 2.3), n = tileFbm(a * 2.4, r / 11, 0, 0, 3, 4), n2 = tileFbm(a * 1.1, r / 3.2, 0, 0, 2, 7);
    const inner = 22 + 60 * age ** 0.8 + 34 * out + 12 * (n - 0.5), outer = 101 - 5 * age - 3 * n2;
    if (r < inner || r > outer) return;
    const v = (r - inner) / Math.max(1, outer - inner);
    const heat = v * 0.95 + 0.25 * (1 - age) - out * 0.75 + (n2 - 0.5) * 0.55;
    if (n < out * 1.05 - 0.12) return;                                       // 찢어진다
    const c = heat > 0.92 ? C[4] : heat > 0.68 ? C[3] : heat > 0.4 ? C[2] : heat > 0.15 ? C[1] : C[0];
    p.blendPx(sx, sy, c, clamp((0.4 + v * 0.7) * (1 - age * 0.45)) * (1 - out ** 2));
  });
  // 날이 지난 바깥으로 튀는 쇳물
  for (let i = 0; i < 26; i++) {
    const u = R.next(), a0 = -HALF + 2 * HALF * u, s = clamp((t - SW * u) / R.range(0.18, 0.34));
    if (s <= 0 || s >= 1) continue;
    const a = a0 + 0.22 * s, r = R.range(78, 98) + 11 * s, z = R.range(1.2, 2.4) * (1 - s) + 0.3;
    p.disc(Math.cos(a) * r, Math.sin(a) * r, z, s < 0.35 ? C[4] : s < 0.7 ? C[3] : C[2], 1);
  }
}
