// FA-01 버스트 포구 섬광: 넓은 빔(폭 48)의 뿌리를 덮는 큰 섬광. 회전시키지 않는다.
// 좌우 대칭의 넓은 렌즈 모양 섬광(흰 심지 → 연노랑 → 호박색 → 주황 → 짙은 테)과 옆으로 길게 뻗는 빛살 한 쌍, 위로 솟는 빛기둥.
// 크기와 밝기가 매끈하게 맥동한다(무작위 깜빡임·불티 없음). 맨 바깥은 진짜 알파로 옅어진다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 muzzle wide", desc: "A large clean pulsing flare at the root of a wide upward beam: a symmetric lens of light, long side rays and an upward column.",
  tags: ["dsrl", "muzzle", "burst", "loop"],
  size: [80, 40], origin: [40, 28], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.9 + 0.1 * Math.cos(k * Math.PI * 2);
  const RX = 33 * s, UP = 18 * s, DN = 8 * s, RAY = 40 * s;
  paint(p, -40, -28, 40, 12, (x, y) => {
    const ax = Math.abs(x), dy = y + 0.5;
    const ry = dy < 0 ? UP : DN, e = Math.hypot(ax / RX, dy / ry);
    const spike = dy < 0 && ax < 22 ? 1 - (-dy) / (30 * s) - (ax / 22) ** 2 * 0.5 : 0;
    const ray = Math.abs(dy) < 1.5 ? (1 - ax / RAY) * (Math.abs(dy) < 0.5 ? 1 : 0.7) : 0;
    const I = Math.max(1 - e, spike * 0.75, ray * 0.55);
    if (I <= 0) return;
    if (I > 0.6) return [WHITE, 1];
    if (I > 0.42) return [C[3], 1];
    if (I > 0.26) return [C[2], 1];
    if (I > 0.13) return [C[1], 1];
    if (I > 0.06) return [C[0], 1];
    return [C[0], I / 0.06];
  });
}
