// 시오리 낫바람(반복): 오른쪽으로 날아가는 초승달 칼바람. 앞날은 흰 날, 몸은 연파랑 → 파랑으로 식고,
// 뒤쪽 안쪽 가장자리에서 혼불 혀가 너울거리며 떨어져 나간다. 가운데에 붉은 실 한 가닥(시오리의 붉은 끈).
import { fit, WHITE, clamp, cycle, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori crescent", desc: "A flying scythe-wind crescent facing right, looping: a white leading edge, a pale-to-blue body, soul-flame tongues flickering off its trailing hollow, a thin crimson thread inside.",
  tags: ["dsrl", "slash", "soul", "projectile", "loop"],
  size: [56, 88], density: 2, origin: [28, 44], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], red: "#ff4a6a" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const cx = -10, Ro = 18, SP = 1.05;
  p.each(-12, -20, 10, 20, (x, y, sx, sy) => {
    const dx = x - cx, d = Math.hypot(dx, y), g = Math.atan2(y, dx);
    if (Math.abs(g) > SP) return;
    const u = g / SP;                                            // -1 ~ 1
    const th = 6.2 * Math.cos(u * Math.PI / 2) ** 1.3 + 0.4;     // 가운데 두껍고 끝은 뾰족
    const fl = 0.9 * Math.sin(ph * 2 + u * 7) * (1 - Math.abs(u));
    const inner = Ro - th + fl;
    if (d > Ro || d < inner) return;
    const q = (d - inner) / (Ro - inner + 0.01);               // 0 안쪽 → 1 앞날
    let c = q > 0.84 ? WHITE : q > 0.6 ? C[3] : q > 0.28 ? C[2] : C[1];
    if (Math.abs(q - 0.45) < 0.09 && Math.abs(u) < 0.55) c = hex(o.red);
    p.blendPx(sx, sy, c, q > 0.28 ? 1 : 0.7);
  });
  // 뒤로 떨어져 나가는 혼 혀
  cycle(t, meta.duration, 6, 7, (g) => g.range(0.16, 0.26), (age, L, r) => {
    const u = age / L, a = r.range(-0.8, 0.8), d0 = Ro - 6;
    const x = cx + Math.cos(a) * d0 - 7 * u, y = Math.sin(a) * d0 + Math.sin(ph + a * 5) * 1.2;
    p.blend(x, y, u < 0.3 ? C[3] : C[2], 0.85 * (1 - u));
  });
}
