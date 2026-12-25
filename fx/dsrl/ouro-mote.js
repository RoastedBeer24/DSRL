// 우로보로스(플레이어) 버스트 '한입': 빨려드는 빛줄기(반복). 오른쪽으로 날아가는 혜성 모양 — 흰 머리, 금빛 몸, 호박빛으로 가늘어지는 꼬리.
// 게임이 방향을 돌려 쓴다(고리의 몸을 타고 넘어가는 삼킨 빛, 턱이 닫힐 때 화면 가운데로 빨려드는 빛). 0.2초 한 바퀴.
import { fit, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL ouro mote", desc: "A streak of swallowed light facing right: white head, gold body, amber tail tapering away, flickering. Seamless loop.",
  tags: ["dsrl", "dragon", "gold", "projectile", "loop"],
  size: [68, 22], density: 2, origin: [56, 11], duration: 0.2, loop: true, fps: 30, bg: "dark",
  options: { palette: ["#5a3208", "#b87414", "#f0ae2c", "#ffd95e", "#fff6cc"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = t / meta.duration, TAU = Math.PI * 2;
  const L = 24 + 2.5 * Math.sin(ph * TAU);
  p.each(-L - 2, -5, 5, 5, (x, y, sx, sy) => {
    if (x > 0) {
      // 둥근 머리
      const d = Math.hypot(x, y) / 3.2;
      if (d < 1) p.blendPx(sx, sy, d < 0.45 ? WHITE : d < 0.75 ? C[4] : C[3], d < 0.75 ? 1 : 0.8);
      return;
    }
    const q = -x / L;
    if (q > 1) return;
    const w = 3.2 * (1 - q) ** 1.5 + 0.35 * Math.sin(ph * TAU * 2 + q * 9) * q;
    const e = Math.abs(y) / Math.max(w, 0.25);
    if (e > 1) return;
    const heat = (1 - q) * (1 - e * 0.55);
    p.blendPx(sx, sy, heat > 0.72 ? WHITE : heat > 0.5 ? C[4] : heat > 0.3 ? C[3] : heat > 0.14 ? C[2] : C[1], Math.min(1, 0.25 + heat * 1.2) * (1 - q * 0.55));
  });
}
