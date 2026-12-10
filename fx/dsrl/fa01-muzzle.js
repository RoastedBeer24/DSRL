// FA-01 총구 섬광: 빔이 나오는 자리에서 계속 빛나는 불꽃. 빔은 위로 나간다. 회전시키지 않는다.
// 좌우 대칭의 납작한 렌즈 모양 섬광(흰 심지 → 연노랑 → 호박색 → 주황 테)에 위로 짧은 빛기둥, 옆으로 가는 빛살 한 쌍.
// 크기와 밝기가 매끈하게 맥동한다(무작위 깜빡임 없음). 맨 바깥 테는 진짜 알파로 옅어진다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 muzzle", desc: "A clean pulsing muzzle flare at the root of an upward beam: a symmetric lens of light, a short upward spike and a pair of side rays.",
  tags: ["dsrl", "muzzle", "loop"],
  size: [32, 20], origin: [16, 13], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.88 + 0.12 * Math.cos(k * Math.PI * 2);
  const RX = 11 * s, UP = 6.5 * s, DN = 3.5 * s, RAY = 15 * s;
  paint(p, -16, -13, 16, 7, (x, y) => {
    const ax = Math.abs(x), dy = y + 0.5;                 // 가운데 줄: dy = 0
    // 렌즈: 위로 더 높고 아래는 낮다
    const ry = dy < 0 ? UP : DN, e = Math.hypot(ax / RX, dy / ry);
    // 위로 솟는 빛기둥 (빔 폭 안쪽)
    const spike = dy < 0 && ax < 3 * s ? 1 - (-dy) / (12 * s) - ax / (3 * s) * 0.6 : 0;
    // 옆 빛살: 가운데 한 줄
    const ray = Math.abs(dy) < 0.5 ? 1 - ax / RAY : 0;
    const I = Math.max(1 - e, spike * 0.8, ray * 0.55);
    if (I <= 0) return;
    if (I > 0.62) return [WHITE, 1];
    if (I > 0.42) return [C[3], 1];
    if (I > 0.24) return [C[2], 1];
    if (I > 0.1) return [C[1], 1];
    return [C[1], I / 0.1];
  });
}
