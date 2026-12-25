// 균열의 베드르폴니르 '삼킨 수리': 돌풍(반복 0.6초, 오른쪽으로 분다. 가로로 이어 붙이는 타일 96×64).
// 옅은 청록 바람 줄기가 물결치며 흐른다. 탄(흰·금·보라 깃)과 헷갈리지 않게 탄에 없는 색만 쓰고 깃은 싣지 않는다.
// 줄기는 한 바퀴에 타일 너비의 정수배를 가므로 이음매 없이 반복되고, 왼쪽·오른쪽 끝이 이어진다.
import { fit, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir gust tile", desc: "A tileable band of wind blowing right: thin wavy pale teal streaks, no white heads, no feathers, so it never reads as bullets.",
  tags: ["dsrl", "wind", "tile", "loop"],
  size: [192, 128], density: 2, origin: [0, 0], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0e3a3a", "#1f6e6a", "#3fa8a0", "#7fd8cc", "#b8f0e6"], pale: "#4a9890", seed: 11 },
};
const TW = 96;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed);
  for (let i = 0; i < 13; i++) {
    const y0 = 3 + (i * 58) / 12 + R.range(-1.5, 1.5), n = i % 3 === 0 ? 2 : 1, len = R.range(16, 38), x0 = R.range(0, TW), m = 1 + (i % 2), ph = R.range(0, TAU);
    const gold = i % 3 !== 1, head = x0 + k * TW * n;
    for (let j = 0; j < len; j += 0.5) {
      const xx = ((head - j) % TW + TW) % TW, yy = y0 + Math.sin((xx / TW) * TAU * m + ph) * 1.6;
      const f = 1 - j / len;
      p.blend(xx, yy, j < len * 0.3 ? C[3] : gold ? C[2] : o.pale, (n === 2 ? 0.6 : 0.4) * f * f + 0.04);
    }
  }
}
