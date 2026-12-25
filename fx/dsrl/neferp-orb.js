// 네페르(플레이어)의 태양 구슬(반복): 작은 태양 하나. 흰 심지 → 연금빛 → 금 → 주황 테, 둘레에 짧은 빛살 여덟이 돌며
// 길고 짧게 번갈아 숨 쉬고, 코로나 테가 반짝 일렁인다. 탄을 돌리지 않고 그린다(꼬리는 게임이 그린다). 0.4초.
import { fit, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer sun orb", desc: "A tiny sun: white core, pale gold, gold, orange rim; eight short rays turn and breathe long/short, a flickering corona.",
  tags: ["dsrl", "projectile", "loop", "sun", "holy"],
  size: [34, 34], density: 2, origin: [16, 16], duration: 0.4, loop: true, fps: 20, bg: "dark",
  // 테, 금, 연금, 빛살
  options: { palette: ["#c0480c", "#ffb02a", "#fff0a0", "#ffd860"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, rot = k * TAU / 4;
  // 빛살: 가늘고 끝이 옅어진다. 짝수·홀수가 번갈아 길어진다
  for (let i = 0; i < 8; i++) {
    const a = rot + i * TAU / 8, L = 2.2 + 2.0 * (0.5 + 0.5 * Math.sin(k * TAU + (i % 2) * Math.PI));
    for (let d = 4.2; d <= 4.2 + L; d += 0.5) {
      const q = (d - 4.2) / L;
      p.blend(Math.cos(a) * d, Math.sin(a) * d, q < 0.4 ? C[2] : C[3], 0.85 * (1 - q));
    }
  }
  // 원반
  p.each(-5, -5, 5, 5, (x, y, px, py) => {
    const r = Math.hypot(x + 0.5, y + 0.5);
    if (r > 4.0) return;
    const c = r < 1.4 ? WHITE : r < 2.4 ? C[2] : r < 3.3 ? C[1] : C[0];
    p.blendPx(px, py, c, r > 3.6 ? 0.7 : 1);
  });
  // 코로나 반짝임: 테 위 한 점이 돈다
  const ca = -k * TAU;
  p.blend(Math.cos(ca) * 3.5, Math.sin(ca) * 3.5, WHITE, clamp(0.8));
}
