// FA-00(플레이어) 소형 미사일: 오른쪽이 진행 방향. 하얀 탄두와 회색 몸통, 꼬리 날개 한 쌍, 뒤로 흔들리는 청록 분사 불꽃.
// 탄두는 흰색 → 연청록, 몸통은 어두운 금속에 청록 띠 한 줄. 불꽃은 흰 심지 → 연청록 → 청록 → 짙은 청록으로 가늘어지며
// 진짜 알파로 옅어진다. 불꽃 길이가 매끈하게 맥동한다(무작위 깜빡임 없음).
import { fit, WHITE, hex } from "../../core/index.js";

export const meta = {
  name: "DSRL fa00p missile", desc: "A tiny micro-missile facing right: white warhead, dark metal body with one cyan band, two tail fins and a pulsing cyan exhaust flame.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 16], origin: [22, 8], density: 2, duration: 0.15, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 1 },
};

const METAL = hex("#5a6878"), METAL_D = hex("#2e3644"), METAL_L = hex("#a8b4c4");
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.5 + 0.5 * Math.cos(k * Math.PI * 2);
  const FL = 6 + 2 * s;                                      // 불꽃 길이
  paint(p, -11, -4, 7, 4, (x, y) => {
    const ay = Math.abs(y);                                  // 가운데 두 줄: 0.5
    // 탄두 (x 3..6)
    if (x >= 3 && x < 6) {
      if (ay > 1 || (x >= 5 && ay > 0.5 && false)) return;
      return [x >= 5 ? C[3] : WHITE, x >= 5 && ay > 0.5 ? 0 : 1];
    }
    // 몸통 (x -3..3), 위는 밝고 아래는 어둡다
    if (x >= -3 && x < 3) {
      if (ay > 1) return;
      if (x >= 0 && x < 1) return [C[2], 1];                 // 청록 띠
      return [y < 0 ? METAL_L : METAL, 1];
    }
    // 꼬리 날개 (x -4..-2, 위아래로 한 칸씩 더)
    if (x >= -4 && x < -2 && ay > 1 && ay < 2) return [METAL_D, 1];
    // 분사 불꽃 (x < -3)
    if (x < -3) {
      const q = (-3 - x) / FL;                               // 0(노즐) → 1(끝)
      if (q > 1) return;
      const h = 1.5 * (1 - q * 0.7);
      if (ay > h) return;
      const c = q < 0.2 && ay < 1 ? WHITE : q < 0.45 ? C[3] : q < 0.75 ? C[2] : C[1];
      return [c, Math.min(1, (1 - q) * 1.8)];
    }
  });
}
