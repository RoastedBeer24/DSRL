// 실바(플레이어) 강화 '황금 꽃잎'(반복): 오른쪽으로 날아가는 커다란 금빛 꽃잎. 나풀나풀 뒤집히며(폭이 넓어졌다 좁아짐)
// 앞 끝이 희게 빛나고, 잎맥이 금빛으로 비치며, 뒤로 금가루 꼬리가 길게 끌린다.
import { fit, WHITE, clamp, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva golden petal", desc: "A big golden petal flying right, looping: it flutters (its width flips wide and narrow), the front tip glows white, gold veins shine through, a long trail of gold dust.",
  tags: ["dsrl", "forest", "flower", "projectile", "loop"],
  size: [76, 40], density: 2, origin: [48, 20], duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a4008", "#c87a10", "#ffb040", "#ffe08a", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const flat = 0.45 + 0.55 * Math.abs(Math.cos(ph));
  const W = 6 * flat;
  p.each(-10, -7, 11, 7, (x, y, sx, sy) => {
    const u = (x + 0.5 + 9) / 19;
    if (u < 0 || u > 1) return;
    const half = W * Math.sin(Math.PI * Math.pow(u, 0.75));
    const ay = Math.abs(y + 0.5 - Math.sin(ph) * 0.8 * u);
    if (ay > half) return;
    const q = ay / Math.max(half, 0.01);
    const vein = (Math.abs(q) < 0.12) || (Math.abs(((x + ay * 1.4) % 4 + 4) % 4 - 2) < 0.4 && q < 0.7 && u > 0.2);
    const front = Math.cos(ph) > 0;
    let c = q > 0.8 ? C[1] : vein ? (front ? C[3] : C[2]) : front ? C[2] : C[3];
    if (u > 0.85) c = u > 0.93 ? WHITE : C[3];
    p.blendPx(sx, sy, c, q > 0.9 ? 0.8 : 1);
  });
  cycle(t, meta.duration, 7, 41, (g) => g.range(0.22, 0.4), (age, L, r) => {
    const u = age / L;
    p.blend(-9 - 12 * u - r.range(0, 2), r.range(-3, 3) * (0.5 + u), u < 0.25 ? WHITE : r.next() < 0.5 ? C[3] : C[2], 0.9 * (1 - u));
  });
}
