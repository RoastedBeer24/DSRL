// 세계수의 숲 실바 겹 1 '민들레 홀씨': 솜털 공이 펑 터지며 홀씨가 사방으로 퍼진다.
// 0~0.1 흰 솜털 공이 부풀고, 0.08~0.9 갓털 달린 홀씨(가는 대 + 작은 우산)가 빙글 돌며 퍼지다 천천히 가라앉고 옅어진다.
// 흰 갓털, 크림 대, 연두 씨앗. 0.9초.
import { fit, ease, WHITE, Rng, clamp, seg } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva dandelion", desc: "A dandelion puffball bursts and its parachute seeds scatter outward, spinning and drifting down as they fade.",
  tags: ["dsrl", "forest", "nature", "one-shot"],
  size: [192, 192], density: 2, origin: [96, 96], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a3010", "#6fc46a", "#d8f0a0", "#fff8e0", "#ffffff"], seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const R = new Rng(o.seed);
  // 솜털 공: 부풀었다가 터지며 사라진다
  const puff = seg(t, 0, 0.1), pop = seg(t, 0.08, 0.2);
  if (pop < 1) {
    const r = 5 + 4 * ease.outCubic(puff) + 6 * pop;
    for (let i = 0; i < 40; i++) {
      const a = i / 40 * Math.PI * 2;
      for (let j = 0; j < 3; j++) p.blend(Math.cos(a) * (r - j), Math.sin(a) * (r - j), j ? C[3] : WHITE, (0.8 - j * 0.25) * (1 - pop));
    }
  }
  // 홀씨
  for (let i = 0; i < 14; i++) {
    const a = i / 14 * Math.PI * 2 + R.range(-0.2, 0.2), sp = R.range(34, 52);
    const tt = Math.max(0, t - 0.08);
    const d = sp * (1 - Math.exp(-tt * 4)) / 4 * 2.2;
    const x = Math.cos(a) * (4 + d), y = Math.sin(a) * (4 + d) + 14 * tt * tt;
    const f = 1 - seg(t, 0.5, 0.88), spin = a + tt * 3;
    // 대: 씨앗(아래)에서 갓털(위)로
    const ux = Math.cos(spin) * 0.3, uy = -1;
    p.blend(x, y, C[1], f);
    for (let s = 1; s <= 3; s++) p.blend(x + ux * s, y + uy * s, C[2], 0.7 * f);
    // 갓털: 작은 부채
    const hx = x + ux * 4, hy = y + uy * 4;
    for (let q = -2; q <= 2; q++) p.blend(hx + q, hy - (Math.abs(q) === 2 ? 0 : 1), q === 0 ? WHITE : C[3], 0.85 * f);
  }
}
