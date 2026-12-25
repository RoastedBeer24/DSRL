// FA-00(플레이어) 버스트 드론: 오른쪽이 앞(게임이 조준 방향으로 돌린다). 위에서 본 삼각 날개(델타익) 기체.
// 금속 날개는 위쪽이 밝고 아래쪽이 어둡다. 날개 앞전을 따라 청록 빛줄이 흐르고, 날개 끝 표시등이 깜빡이며,
// 앞머리 센서 눈이 청록 → 흰빛으로 맥동한다. 뒤 가운데 분사구에서 흰 심지 → 청록 불꽃이 짧게 흔들린다.
import { fit, WHITE, hex } from "../../core/index.js";

export const meta = {
  name: "DSRL fa00p drone", desc: "A sleek delta-wing attack drone seen from above, facing right: metal wings lit on top, a cyan light running along the leading edges, blinking wingtip lights, a pulsing sensor eye and a short cyan thruster flame.",
  tags: ["dsrl", "drone", "loop"],
  size: [48, 32], origin: [24, 16], density: 2, duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 4 },
};

const L = hex("#c4d0e0"), M = hex("#7a889e"), Dk = hex("#475266"), DD = hex("#2a3140");
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.5 + 0.5 * Math.cos(k * Math.PI * 2);
  const blink = k < 0.5;
  paint(p, -12, -8, 12, 8, (x, y) => {
    const ay = Math.abs(y), sg = y < 0 ? -1 : 1;
    // 날개: x -6 에서 반폭 6, 앞(x 9)으로 갈수록 좁아진다. 동체: 반폭 1.6, x -7..10
    const wing = x >= -6 && x <= 8 ? 6.2 - (x + 6) * 0.42 : -1;
    const body = x >= -7 && x <= 10 ? (x > 7 ? 1.6 - (x - 7) * 0.5 : 1.6) : -1;
    const inW = wing > 0 && ay <= wing, inB = body > 0 && ay <= body;
    if (inW || inB) {
      // 앞머리 센서 눈
      if (inB && x >= 6 && x < 8 && ay < 0.6) return [s > 0.55 ? WHITE : C[3], 1];
      // 날개 끝 표시등
      if (inW && !inB && x < -4.5 && ay > 4.6) return [blink ? C[3] : C[1], 1];
      // 날개 앞전: 바깥 한 칸에 청록 빛줄
      if (inW && !inB && ay > wing - 1) return [sg < 0 ? C[3] : C[2], 1];
      // 동체: 가운데 줄은 밝은 금속, 양옆은 어둡게
      if (inB) return [ay < 0.6 ? L : sg < 0 ? M : Dk, 1];
      // 날개 면: 위쪽은 밝고, 뒤쪽 끝 한 줄은 어둡다
      if (x < -5) return [DD, 1];
      return [sg < 0 ? (ay > 3 ? L : M) : (ay > 3 ? M : Dk), 1];
    }
    // 분사 불꽃
    if (x < -7 && ay < 1.2) {
      const q = (-7 - x) / (3.5 + 2 * s);
      if (q > 1) return;
      return [q < 0.3 ? WHITE : q < 0.6 ? C[3] : C[2], Math.min(1, (1 - q) * 1.8)];
    }
  });
}
