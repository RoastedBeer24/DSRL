// 무명객 버스트 '폭풍의 눈'의 끝: 눈이 닫히며 터져 나가는 큰 돌풍(한 번, 0.55초, 위에서 본 모습).
// mumyeong-gust 와 같은 소용돌이를 두 배로 키우고 바람 띠와 깃을 늘렸다.
import { fit } from "../../core/index.js";
import { swirl } from "./mumyeong-gust.js";

export const meta = {
  name: "DSRL mumyeong gale", desc: "The storm's eye closing: a big burst of spiral wind bands unwinding outward with a flash, a ring and many white feathers.",
  tags: ["dsrl", "wind", "storm", "one-shot"],
  size: [168, 168], origin: [84, 84], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], seed: 23 },
};

export function draw(p, t, o) {
  swirl(p, t / meta.duration, fit(o.palette, 5), o.seed, 2.2, 6, 10);
}
