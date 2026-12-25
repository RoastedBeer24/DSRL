// 로키(서리 거인): 거인의 손이 바닥을 친다. 얼음 가시가 방사형으로 솟았다가 부서져 조각으로 흩어지고 눈가루가 고리로 밀려난다. 0.65초.
import { fit, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL loki slam", desc: "A frost giant's hand hits the ground: ice spikes burst outward, shatter into shards, and a ring of powder snow rolls away.",
  tags: ["dsrl", "aurora", "ice", "one-shot"],
  size: [224, 192], density: 2, origin: [112, 100], duration: 0.65, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#14285a", "#2a78c8", "#5ad8ff", "#b8f2ff", "#ffffff"], seed: 11 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const R = new Rng(o.seed), out = 1 - (1 - k) * (1 - k);
  for (let i = 0; i < 22; i++) {
    const a = (i / 22) * Math.PI * 2 + R.range(-0.1, 0.1), d = R.range(30, 46) * out;
    p.disc(Math.cos(a) * d, Math.sin(a) * d * 0.7, R.range(2, 4.5) * (0.6 + 0.6 * k), i % 2 ? C[4] : C[3], 0.4 * (1 - k));
  }
  p.glow(0, 0, 26, C[2], 0.7 * (1 - k));
  // 가시: 확 솟았다가, 부서질 때는 뿌리부터 사라지며 끝이 바깥으로 날아간다 (망점 없이 크기로 줄인다)
  const g = clamp(k / 0.14), br = clamp((k - 0.4) / 0.5);
  for (let i = 0; i < 11; i++) {
    const a = (i / 11) * Math.PI * 2 + R.range(-0.18, 0.18), len = R.range(22, 38), w = R.range(3, 4.6) * (1 - br), fly = R.range(5, 13), ca = Math.cos(a), sa = Math.sin(a) * 0.8;
    const L = len * g + br * fly * 0.5, r0 = 5 + br * (len - 6);
    if (br < 1) {
      p.poly([[ca * r0 - sa * w, sa * r0 + ca * w], [ca * L, sa * L], [ca * r0, sa * r0]], C[3]);
      p.poly([[ca * r0 + sa * w, sa * r0 - ca * w], [ca * L, sa * L], [ca * r0, sa * r0]], C[1]);
      p.line(ca * r0, sa * r0, ca * L, sa * L, WHITE);
    }
    if (br > 0) for (let j = 0; j < 2; j++) {
      const d = len * (0.6 + 0.4 * j) + br * fly, x = ca * d, y = sa * d + br * br * 12, s = 2.2 * (1 - br);
      if (s > 0.4) p.poly([[x - s, y], [x, y - s * 1.6], [x + s, y], [x, y + s * 1.2]], j ? C[4] : C[2]);
    }
  }
  const f = clamp(1 - k / 0.25);
  if (f > 0) p.disc(0, 0, 13 * f + 2, WHITE, f);
}
