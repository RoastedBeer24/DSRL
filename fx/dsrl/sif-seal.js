// 시페르비아: 천상천하의 문장 (2.4초 반복). 원점이 가슴 보석. 몸 뒤에 깔린다.
// 두 겹 별 문양(바깥 여덟 꼭지 금, 안쪽 네 꼭지 하늘빛)이 서로 반대로 돌고, 둘레 고리에 작은 점이 흐른다.
import { fit, WHITE, TAU } from "../../core/index.js";

export const meta = {
  name: "DSRL siferbia seal", desc: "A double star sigil: an eight-point gold star and a four-point sky-blue star counter-rotate inside a ring of flowing dots.",
  tags: ["dsrl", "sigil", "loop", "ground"], size: [128, 128], origin: [64, 64], duration: 2.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a3a8a", "#6ab8ff", "#8a5a10", "#e8c060", "#fff0b0"] },
};

const star = (p, n, R, r, rot, c, a) => {
  const pts = [];
  for (let i = 0; i <= n * 2; i++) { const th = rot + i / (n * 2) * TAU, rr = i % 2 ? r : R; pts.push([Math.cos(th) * rr, Math.sin(th) * rr]); }
  for (let i = 0; i < pts.length - 1; i++) p.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], c, a);
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = t / meta.duration;
  p.ring(0, 0, 56, 1, C[2], 0.8); p.ring(0, 0, 50, 1, C[3], 0.6);
  for (let i = 0; i < 24; i++) { const th = i / 24 * TAU + ph * TAU / 3; p.blend(Math.cos(th) * 53, Math.sin(th) * 53, i % 6 === 0 ? WHITE : C[4], i % 6 === 0 ? 1 : 0.6); }
  star(p, 8, 48, 26, ph * TAU / 8, C[3], 0.75);
  star(p, 4, 30, 12, -ph * TAU / 4, C[1], 0.85);
  p.ring(0, 0, 10, 1, C[1], 0.7);
  p.glow(0, 0, 10, C[1], 0.3);
}
