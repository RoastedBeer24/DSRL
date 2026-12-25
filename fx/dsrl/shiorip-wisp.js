// 시오리(플레이어) 기본 공격 혼불(반복): 오른쪽으로 날아가는 푸른 도깨비불 한 송이.
// 둥근 머리는 흰 심지 → 연파랑 → 파랑, 뒤로 너울거리는 꼬리가 두세 갈래 혀로 갈라져 흩어진다. 꼬리 끝에서 작은 혼 부스러기가 떨어진다.
import { fit, WHITE, clamp, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori wisp", desc: "A blue will-o'-wisp flying right, looping: a round white-hot head ringed pale and blue, a flickering forked tail streaming behind, tiny soul flecks peeling off its end.",
  tags: ["dsrl", "ghost", "fire", "soul", "projectile", "loop"],
  size: [68, 32], density: 2, origin: [48, 16], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  // 꼬리: 머리 뒤(-x)로 늘어져 위아래로 너울댄다. 갈래 둘이 엇갈려 흔들린다
  p.each(-18, -6, 4, 6, (x, y, sx, sy) => {
    if (x > 1) return;
    const v = clamp(-x / 17);                                   // 0 머리 → 1 꼬리 끝
    let best = 9;
    for (let f = 0; f < 2; f++) {
      const sw = Math.sin(ph * (f ? -1 : 1) + v * 5 + f * 2) * 2.2 * v + (f ? 1 : -1) * 1.1 * v * v;
      best = Math.min(best, Math.abs(y - sw));
    }
    const half = 3.4 * (1 - v) ** 0.8 + 0.3;
    if (best > half) return;
    const q = best / half, heat = (1 - q) * (1 - v);
    const c = heat > 0.62 ? WHITE : heat > 0.36 ? C[3] : heat > 0.14 ? C[2] : C[1];
    p.blendPx(sx, sy, c, v > 0.75 ? 0.55 : 0.92);
  });
  // 머리: 둥근 불덩이 (앞이 조금 납작)
  p.each(-5, -5, 5, 5, (x, y, sx, sy) => {
    const d = Math.hypot(x * (x > 0 ? 1.15 : 0.95), y);
    const R = 3.9 + 0.3 * Math.sin(ph * 2);
    if (d > R) return;
    const q = d / R;
    const c = q < 0.42 ? WHITE : q < 0.68 ? C[3] : q < 0.88 ? C[2] : C[1];
    p.blendPx(sx, sy, c, 1);
  });
  // 혼 부스러기: 꼬리 끝에서 떨어져 뒤로 흩어진다
  cycle(t, meta.duration, 5, 11, (g) => g.range(0.2, 0.32), (age, L, r) => {
    const u = age / L, x = -10 - 9 * u - r.range(0, 3), y = r.range(-3, 3) + Math.sin(ph + r.range(0, 6)) * 1.5 * u;
    p.blend(x, y, u < 0.3 ? C[3] : C[2], 0.9 * (1 - u));
  });
}
