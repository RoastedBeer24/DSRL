// 균열의 베드르폴니르 '삼킨 수리': 내리꽂는 수리의 그림자(반복 0.5초, 위에서 본 모습, 머리가 아래).
// 먹빛 보라 몸에 날개 앞 가장자리와 칼깃 끝만 금빛으로 탄다. 날개가 살짝 접혔다 펴지며 칼깃 끝이 갈라진다. 눈 둘은 금빛 점.
// 게임이 급강하 길을 따라 옮겨 그린다(예고는 옅게, 본체는 진하게).
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir eagle shadow", desc: "Top-down shadow of a diving eagle, head down: ink-violet body with only the wing leading edges and primary tips burning gold, wings flexing slightly, two gold eyes.",
  tags: ["dsrl", "rift", "bird", "loop"],
  size: [264, 184], density: 2, origin: [132, 92], duration: 0.5, loop: true, fps: 16, bg: "dark",
  options: { palette: ["#0a0518", "#2a1a4a", "#8a6410", "#ffd24a", "#fff4c4"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, fl = Math.sin(k * TAU);
  const S = 58 - 5 * (0.5 + 0.5 * fl);                         // 날개 반폭: 접혔다 펴진다
  p.each(-65, -45, 65, 45, (x, y, sx, sy) => {
    const ax = Math.abs(x);
    // 몸통과 머리(아래), 꼬리(위 부채)
    const body = (ax / 7.5) ** 2 + ((y - 4) / 17) ** 2;
    const head = Math.hypot(ax / 1.1, y - 24) < 5.2;
    const beak = y > 27 && y < 34 && ax < (34 - y) * 0.5;
    const tail = y < -10 && y > -34 && ax < 4 + (-10 - y) * 0.42 && (y > -31 || Math.sin(ax * 1.9) > -0.3);
    // 날개: 앞 가장자리(아래쪽)와 뒤 가장자리(위쪽) 사이
    const un = ax / S;
    let wing = false, lead = 0, trail = 0;
    if (ax > 4 && un < 1) {
      lead = 9 + 5 * Math.sin(un * 2.3) - un * un * 21 + fl * 2 * un;
      const chord = 23 * (1 - 0.5 * un) * (1 - clamp((un - 0.86) / 0.14) ** 2 * 0.8);
      trail = lead - chord + 1.6 * Math.abs(Math.sin(ax * 0.62));
      wing = y < lead && y > trail;
      if (wing && un > 0.66 && Math.sin(ax * 1.25 + 0.6) > 0.72 && y < lead - chord * 0.42) wing = false;   // 갈라진 칼깃
    }
    if (!(wing || body < 1 || head || beak || tail)) return;
    if (beak) return p.blendPx(sx, sy, C[3], 1);
    if (head && Math.hypot(ax - 2.4, y - 25.5) < 1.1) return p.blendPx(sx, sy, C[4], 1);            // 눈
    if (wing && !(body < 1)) {
      if (lead - y < 1.6) return p.blendPx(sx, sy, lead - y < 0.7 ? C[4] : C[3], 0.95);             // 타는 앞 가장자리
      if (y - trail < 2.2 && un > 0.3) return p.blendPx(sx, sy, C[2], 0.9);                          // 깃 끝
      const band = Math.sin((y - lead) * 0.9 + ax * 0.12);
      return p.blendPx(sx, sy, band > 0.55 ? C[1] : C[0], 0.9);
    }
    if (tail && y < -28) return p.blendPx(sx, sy, C[2], 0.9);
    p.blendPx(sx, sy, body < 0.45 || head ? C[1] : C[0], 0.92);
  });
}
