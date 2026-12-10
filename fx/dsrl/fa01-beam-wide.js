// FA-01 버스트 빔 몸통: 폭 48 로 그린 넓은 조각. 세로로 32 간격으로 이어 붙인다. 늘리지 않고 쓴다.
// 좌우 대칭의 곧은 띠: 넓은 흰 심지 → 연노랑 → 호박색 → 주황 → 짙은 테, 맨 바깥은 진짜 알파로 옅어진다.
// 움직임: 심지 폭의 은은한 맥동과, 한 조각에 하나씩 위로 흐르는 밝은 마디. 세로 32 주기라 이음매가 없다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 beam wide", desc: "One 32px-tall tile of a wide clean vertical amber beam: straight symmetric bands, broad white core, one bright pulse streaming upward; tiles top to bottom.",
  tags: ["dsrl", "beam", "burst", "loop", "tile"],
  size: [56, 32], origin: [28, 16], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

const H = 32;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -28, -16, 28, 16, (x, y) => {
    const ax = Math.abs(x);
    const core = 10 + 1.2 * pulse;
    if (ax < core) return [WHITE, 1];
    if (ax < core + 4) return [C[3], 1];
    if (ax < 18.5) return [C[2], 1];
    if (ax < 21) return [C[2], 1];
    if (ax < 23) return [C[1], 1];
    if (ax < 24) return [C[0], 1];
    if (ax < 26) return [C[1], ax < 25 ? 0.45 : 0.2];
  });
  // 위로 흐르는 빛: 경계 없이 부드럽게 밝아졌다 옅어지는 덧칠 (토막처럼 보이지 않게)
  paint(p, -28, -16, 28, 16, (x, y) => {
    const ax = Math.abs(x);
    if (ax < 11 || ax >= 21) return null;
    let q = ((y + 16) / H + k) % 1; if (q < 0) q += 1;
    const d = Math.min(q, 1 - q) / 0.3;
    if (d >= 1) return null;
    const s = 0.5 + 0.5 * Math.cos(d * Math.PI);
    return [C[3], 0.6 * s];
  });
}
