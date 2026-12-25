// 광선 뿌리의 섬광(흰 심지): beam-flare 위에 겹친다. 같은 박자. 앞쪽(오른쪽)으로 갈수록 광선 속으로 스며든다. 2배 밀도.
import { WHITE, clamp, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL beam flare core", desc: "White-hot heart for the beam flare: soft star that melts forward into the beam, with flying sparks.",
  tags: ["dsrl", "beam", "muzzle", "loop"], size: [112, 112], origin: [48, 56], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2, options: {},
};
export function draw(p, t) {
  const k = t / meta.duration;
  p.each(-48, -56, 64, 56, (x, y, sx, sy) => {
    const th = Math.atan2(y, x), r = Math.hypot(x * (x > 0 ? 0.42 : 1), y), R = 12 + 3.5 * Math.abs(Math.cos(th * 2.5 + 0.6 * Math.sin(k * TAU))) + Math.sin(k * TAU);
    const a = clamp((R - r) / 9) ** 1.2 * clamp((62 - x) / 30);
    if (a > 0.02) p.blendPx(sx, sy, WHITE, a);
  });
  for (let i = 0; i < 12; i++) {
    const u = (k + rand(i, 1)) % 1, a = (rand(i, 2) - 0.5) * 3.4, d = 16 + 34 * u, x = Math.cos(a) * d, y = Math.sin(a) * d;
    if (x > 60 || Math.abs(y) > 54) continue;
    p.line(x, y, x - Math.cos(a) * 5 * (1 - u), y - Math.sin(a) * 5 * (1 - u), WHITE, 1 - u);
  }
}
