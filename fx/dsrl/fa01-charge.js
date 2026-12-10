// FA-01 충전 임박: 기체 둘레에서 빛 알갱이가 안으로 모여든다. 가운데는 비워 기체가 보이게 한다.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 charge", desc: "Motes of amber light streak inward around the ship as the cannon nears full charge.",
  tags: ["dsrl", "charge", "loop"],
  size: [32, 32], origin: [16, 16], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 5 },
};

const N = 10;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  for (let i = 0; i < N; i++) {
    // 고르게 둘러선 자리에서, 서로 엇갈린 박자로 안쪽으로 빨려든다
    const a0 = (i / N) * TAU + (i % 2) * 0.2, q = (k * 2 + (i * 0.37)) % 1;
    if (q > 0.8) continue;
    const u = q / 0.8, e = u * u, a = a0 + u * 0.7;
    const R = (i % 3 === 0 ? 14 : 12.5), r = R - (R - 6) * e;
    const len = 1 + Math.round(e * 3);
    for (let d = len; d >= 0; d--) {
      const rr = r + d * 1.1, aa = a - d * 0.05;
      const c = d === 0 ? (u > 0.6 ? WHITE : C[3]) : d === 1 ? C[2] : d === 2 ? C[1] : C[0];
      p.px(Math.cos(aa) * rr - 0.5, Math.sin(aa) * rr - 0.5, c);
    }
  }
  // 모여든 빛이 안쪽 고리에서 깜빡인다
  const f = Math.floor(k * 12) % 4;
  for (let i = 0; i < 4; i++) { const a = (i / 4) * TAU + f * 0.39; p.px(Math.cos(a) * 5.5 - 0.5, Math.sin(a) * 5.5 - 0.5, f % 2 ? C[2] : C[3]); }
}
