// 와카모: '들여다본 것' — 하늘에 벌어진 차원의 틈 (2초 반복). 원점이 틈 가운데. 몸 뒤에 깔린다.
// 세로로 갈라진 검보라 틈 테두리가 일렁이고, 안에서 서로 다른 색의 차원 조각(사각·삼각)이 천천히 빠져나와 흩어진다.
import { fit, WHITE, TAU, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL wakamo rift", desc: "A vertical rift in the sky with a shimmering violet rim; shards of other dimensions in different colors drift out and scatter.",
  tags: ["dsrl", "void", "loop"], size: [256, 256], density: 2, origin: [128, 128], duration: 2.0, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#140a28", "#4a2a8a", "#b08cff", "#7ac8ff", "#e8c060", "#ff9ac8"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = t / meta.duration;
  // 틈 (위아래가 뾰족한 렌즈)
  for (let y = -44; y <= 44; y++) {
    const w = 11 * Math.sqrt(Math.max(0, 1 - (y / 44) ** 2)) * (1 + 0.15 * Math.sin(ph * TAU + y * 0.3));
    for (let x = -Math.ceil(w); x <= Math.ceil(w); x++) {
      const d = Math.abs(x) / Math.max(w, 0.5);
      if (d > 1) continue;
      p.blend(x, y, d > 0.8 ? C[2] : d > 0.6 ? C[1] : C[0], d > 0.8 ? 0.9 : 0.85);
    }
    if (Math.abs(y) % 9 === Math.floor(ph * 9)) p.blend(Math.round(w) + 1, y, WHITE, 0.7);
  }
  p.glow(0, 0, 20, C[1], 0.3);
  // 차원 조각
  for (let i = 0; i < 9; i++) {
    const q = (ph + rand(i, 1)) % 1, th = rand(i, 2) * TAU, r = 6 + q * 52;
    const x = Math.cos(th) * r * 1.1, y = Math.sin(th) * r * 0.8, c = C[3 + (i % 3)], a = Math.sin(q * Math.PI);
    const sz = 2 + (i % 2);
    if (i % 2) for (let u = 0; u < sz; u++) for (let v = 0; v < sz; v++) p.blend(x + u, y + v, c, a);
    else for (let u = 0; u <= sz; u++) for (let v = 0; v <= u; v++) p.blend(x + v - u / 2, y + u, c, a);
    p.blend(x, y, WHITE, a * 0.6);
  }
}
