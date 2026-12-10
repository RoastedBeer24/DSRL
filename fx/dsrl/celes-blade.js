// 셀레스 기본 사격: 가늘고 곧은 빛의 검기. 오른쪽이 진행 방향.
import { fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes blade", desc: "A thin straight blade of light: white core, gold edge, a navy-tinted fading tail.",
  tags: ["dsrl", "projectile", "loop"],
  size: [28, 10], origin: [20, 5], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * TAU;
  const tail = 17 + Math.sin(ph) * 1.5;
  p.shade(-20, -4, 8, 4, (x, y, out) => {
    const ay = Math.abs(y);
    // 앞은 뾰족하게, 뒤로 갈수록 가늘게
    const h = x > 2 ? (7 - x) * 0.5 : 2.5 * Math.max(0, (x + tail) / (tail + 2)) ** 0.6;
    if (x > 7 || x < -tail || ay > h) return;
    const u = (x + tail) / (tail + 7);
    if (ay < 0.6 && u > 0.35) return WHITE;
    if (ay < 1.1) { out.a = u > 0.3 ? 1 : 0.4 + u * 2; return u > 0.5 ? C[3] : C[2]; }
    out.a = u > 0.45 ? 1 : u * 2.2;
    return u > 0.55 ? C[2] : u > 0.25 ? C[1] : C[0];
  });
  // 날을 타고 흐르는 반짝임
  const s = -10 + ((t / meta.duration) * 14);
  p.px(s, -0.5, WHITE); p.px(s + 1, -0.5, WHITE); p.px(s, 0.5, WHITE);
  p.glow(2, 0, 5, C[2], 0.5);
}
