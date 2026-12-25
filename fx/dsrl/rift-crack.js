// 균열의 보스(우로보로스·베드르폴니르) 몸 뒤: 공간이 세로로 갈라진 금. 게임이 가로로 늘여 벌린다.
import { fit, clamp, mix, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL rift-crack", desc: "A vertical tear in space: pitch black inside with drifting violet specks, white-hot jagged lip, small side cracks.",
  tags: ["dsrl", "boss"], size: [96, 272], origin: [48, 136], duration: 0.8, loop: true, fps: 10, bg: "dark", density: 2, options: { palette: ["#050208", "#3a1a68", "#a060ff", "#e4ccff"] },
};
const hash = (i, s) => { const v = Math.sin(i * 127.1 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const lerpN = (y, s, st) => { const i = Math.floor(y / st), f = y / st - i; return (hash(i, s) * (1 - f) + hash(i + 1, s) * f) * 2 - 1; };
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = t * Math.PI * 2;
  const F = [-42, -20, 6, 27, 46].map((y, i) => ({ y, d: i % 2 ? 1 : -1, l: 7 + 5 * hash(i, 9), s: (hash(i, 4) - 0.5) * 1.6 }));
  p.each(-24, -68, 24, 68, (x, y, sx, sy) => {
    const v = y / 63; let al = 0, c = C[2];
    if (Math.abs(v) < 1) {
      const mid = 3.2 * lerpN(y + 200, 1, 11) + 1.2 * lerpN(y + 200, 2, 4), half = 5.2 * Math.sqrt(1 - v * v) * (0.72 + 0.28 * lerpN(y + 200, 3, 7)) + 0.35 * Math.sin(ph + y * 0.3), d = Math.abs(x - mid) - half;
      if (d < 0) { al = 0.96; const st = hash(Math.floor(x + 99) * 31 + Math.floor((y + 200)), 7); c = d > -1.3 ? mix(C[1], C[2], clamp(1.2 + d)) : st > 0.965 ? mix(C[1], C[3], 0.5 + 0.5 * Math.sin(ph + st * 900)) : C[0]; }
      else { al = clamp(1 - d / 4.5) ** 2 * 0.55; c = C[2]; }
      const e = clamp(1.25 - Math.abs(d) * 1.15); if (e > 0) { c = mix(C[2], WHITE, e * (0.55 + 0.25 * Math.sin(ph + y * 0.2))); al = Math.max(al, e); }
      for (const f of F) { const u = (x - mid) * f.d - half * 0.8; if (u > 0 && u < f.l) { const k = clamp(1.1 - Math.abs(y - f.y - u * f.s - 1.2 * Math.sin(u * 1.3)) * 1.1) * (1 - u / f.l); if (k > al) { al = k; c = C[3]; } } }
    }
    if (al > 0.02) p.blendPx(sx, sy, c, al);
  });
}
