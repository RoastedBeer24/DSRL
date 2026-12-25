// 실바(플레이어) 강화 '민들레 홀씨'의 솜털 공(반복): 흰 솜털이 사방으로 뻗은 작은 민들레 공이 천천히 돌며 날아간다.
// 솜털 끝마다 우산 모양 점, 가운데는 연두·금빛 씨앗 송이. 뒤로 솜털 몇 가닥이 날린다.
import { fit, WHITE, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva dandelion puff", desc: "A small dandelion clock flying right, looping: white fluff radiating with tiny umbrella tips, slowly turning, a green-gold seed cluster at the core, a few strands drifting behind.",
  tags: ["dsrl", "forest", "dandelion", "projectile", "loop"],
  size: [56, 44], density: 2, origin: [34, 22], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#6a7a8a", "#b8c8d0", "#e8f4f0", "#ffffff"], core: ["#5a8a2a", "#c8d860", "#ffe8a0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), K = fit(o.core, 3), ph = (t / meta.duration) * Math.PI * 2;
  const n = 14;
  for (let i = 0; i < n; i++) {
    const a = i * Math.PI * 2 / n + ph / n * 2, L = 6 + (i % 2) * 1.2;
    for (let d = 1.5; d <= L; d += 0.5) p.blend(Math.cos(a) * d, Math.sin(a) * d, d < 3 ? C[1] : C[2], 0.55 + 0.35 * (d / L));
    const tx = Math.cos(a) * L, ty = Math.sin(a) * L;
    p.blend(tx, ty, WHITE, 1);
    p.blend(tx + Math.cos(a + 1.57) * 0.8, ty + Math.sin(a + 1.57) * 0.8, C[3], 0.7);
    p.blend(tx - Math.cos(a + 1.57) * 0.8, ty - Math.sin(a + 1.57) * 0.8, C[3], 0.7);
  }
  p.disc(0, 0, 2.2, (d) => (d < 0.5 ? K[2] : d < 0.8 ? K[1] : K[0]), 1);
  cycle(t, meta.duration, 3, 13, (g) => g.range(0.3, 0.5), (age, L, r) => {
    const u = age / L, y0 = r.range(-4, 4);
    const x = -6 - 9 * u, y = y0 + Math.sin(u * 6 + y0) * 1.5;
    p.blend(x, y, WHITE, 0.8 * (1 - u));
    p.blend(x - 1, y, C[2], 0.5 * (1 - u));
  });
}
