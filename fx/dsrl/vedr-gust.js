// 균열의 베드르폴니르 '삼킨 수리': 돌풍(반복 0.6초, 오른쪽으로 분다. 가로로 이어 붙이는 타일 96×64).
// 흰 머리에 금빛·옅은 보랏빛 꼬리를 끄는 바람 줄기가 물결치며 흐르고, 수리 깃 셋이 뒤집히며 실려 간다.
// 줄기는 한 바퀴에 타일 너비의 정수배를 가므로 이음매 없이 반복되고, 왼쪽·오른쪽 끝이 이어진다.
import { fit, WHITE, Rng, TAU } from "../../core/index.js";
import { feather } from "./mumyeong-foresee.js";

export const meta = {
  name: "DSRL vedrfolnir gust tile", desc: "A tileable band of wind blowing right: wavy streaks with white heads and gold or pale violet tails, and three eagle feathers tumbling along.",
  tags: ["dsrl", "wind", "tile", "loop"],
  size: [96, 64], origin: [0, 0], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a2608", "#8a6410", "#ffd24a", "#fff4c4", "#ffffff"], pale: "#cdb8ff", seed: 11 },
};
const TW = 96;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed);
  for (let i = 0; i < 13; i++) {
    const y0 = 3 + (i * 58) / 12 + R.range(-1.5, 1.5), n = i % 3 === 0 ? 2 : 1, len = R.range(16, 38), x0 = R.range(0, TW), m = 1 + (i % 2), ph = R.range(0, TAU);
    const gold = i % 3 !== 1, head = x0 + k * TW * n;
    for (let j = 0; j < len; j += 0.5) {
      const xx = ((head - j) % TW + TW) % TW, yy = y0 + Math.sin((xx / TW) * TAU * m + ph) * 1.6;
      const f = 1 - j / len;
      p.blend(xx, yy, j < 1.5 ? WHITE : j < len * 0.35 ? (gold ? C[3] : WHITE) : gold ? C[2] : o.pale, (n === 2 ? 0.85 : 0.6) * f * f + 0.05);
    }
  }
  for (let i = 0; i < 3; i++) {
    const x = (R.range(0, TW) + k * TW) % TW, y = 10 + i * 21 + Math.sin(k * TAU + i * 2.1) * 3, a = k * TAU * (i % 2 ? 1 : -1) + i;
    for (const dx of [0, -TW, TW]) feather(p, x + dx, y, a, 3.4, [C[0], C[1], C[2], C[3], C[3]], 0.9);
  }
}
