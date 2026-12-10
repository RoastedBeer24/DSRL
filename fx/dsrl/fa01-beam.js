// FA-01 주포 빔 몸통: 세로로 32 간격으로 이어 붙이는 조각. 기본 너비 16, 가로로 늘려 쓴다. 에너지가 위로 흐른다.
// 좌우 대칭의 곧은 띠: 흰 심지 → 연노랑 → 호박색 → 주황 테, 맨 바깥 한 칸은 진짜 알파로 옅어진다.
// 움직임: 심지 폭의 은은한 맥동과, 한 조각에 하나씩 위로 흐르는 밝은 마디. 세로 32 주기라 이음매가 없다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa01 beam", desc: "One 32px-tall tile of a clean vertical amber beam: straight symmetric bands, white core, one bright pulse streaming upward; tiles top to bottom.",
  tags: ["dsrl", "beam", "loop", "tile"],
  size: [16, 32], origin: [8, 16], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a2e0a", "#d9661a", "#ffb347", "#fff4d0", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

const H = 32;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -8, -16, 8, 16, (x, y) => {
    const ax = Math.abs(x);                                // 칸 중심: 0.5, 1.5, … 7.5
    const core = 2 + 0.6 * pulse;
    if (ax < core) return [WHITE, 1];
    if (ax < core + 1.5) return [C[3], 1];
    if (ax < 5) return [C[2], 1];
    if (ax < 6) return [C[2], 1];
    if (ax < 7) return [C[1], 1];
    return [C[1], 0.45];
  });
  // 위로 흐르는 빛: 경계 없이 부드럽게 밝아졌다 옅어지는 덧칠 (토막처럼 보이지 않게)
  paint(p, -8, -16, 8, 16, (x, y) => {
    const ax = Math.abs(x);
    if (ax < 2.5 || ax >= 6) return null;
    let q = ((y + 16) / H + k) % 1; if (q < 0) q += 1;
    const d = Math.min(q, 1 - q) / 0.3;
    if (d >= 1) return null;
    const s = 0.5 + 0.5 * Math.cos(d * Math.PI);
    return [C[3], 0.6 * s];
  });
}
