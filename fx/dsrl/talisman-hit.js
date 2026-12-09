// 부적 명중: 붉은 인(印)이 번쩍 찍히고, 종이가 조각나 팔랑이며 흩어진다.
import { Rng, fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman hit", desc: "A paper talisman bursts on contact: a red seal mark flashes, then paper scraps flutter away.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [36, 36], origin: [18, 18], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#c9b48a", "#f4ead0", "#ffffff", "#5a3a2a", "#d8243c", "#ffd9a0"], seed: 6 },
};

export function create(o) {
  const C = fit(o.palette, 6), R = new Rng(o.seed);
  const scraps = Array.from({ length: 8 }, (_, i) => ({ a: (i / 8) * TAU + R.range(-0.3, 0.3), v: R.range(40, 90), w: R.range(0, TAU), c: i % 4 === 0 ? C[4] : i % 2 ? C[1] : C[0] }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = 1 - t / 0.3;
      // 인장: 네모 테두리 안에 십자 획. 찍히는 순간 희고, 곧 붉어지며 사라진다
      if (t < 0.14) {
        const c = t < 0.04 ? WHITE : C[4], s = t < 0.04 ? 5 : 4, a = 1.2 - t / 0.14;
        for (let i = -s; i <= s; i++) { p.px(i, -s, c, a); p.px(i, s, c, a); p.px(-s, i, c, a); p.px(s, i, c, a); }
        for (let i = -s + 2; i <= s - 2; i++) { p.px(i, 0, c, a); p.px(0, i, c, a); }
      }
      // 종이 조각: 팔랑이며(가로·세로로 뒤집히며) 퍼지다 아래로 처진다
      for (const s of scraps) {
        if (k < 0.12) continue;
        const d = s.v * t * (1 - t * 1.3), x = Math.cos(s.a) * d, y = Math.sin(s.a) * d + t * t * 70;
        if (Math.sin(t * 38 + s.w) > 0) p.rect(x, y, 3, 1, s.c); else p.rect(x, y, 1, 3, s.c);
      }
      p.glow(0, 0, 9, C[5], 0.5 * k);
    },
  };
}
