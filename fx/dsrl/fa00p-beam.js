// FA-00(플레이어) 정밀 빔 몸통: 세로로 32 간격으로 이어 붙이는 조각(위로 나간다). 기본 너비 12, 게임이 가로로 늘린다.
// 곧은 대칭 띠: 흰 심지 → 연청록 → 청록 → 짙은 청록 테, 맨 바깥은 진짜 알파로 옅어진다.
// 움직임: 심지의 가는 맥동, 한 조각에 둘씩 위로 빠르게 흐르는 밝은 마디(32 주기라 이음매가 없다).
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa00p beam", desc: "One 32px tile of a thin precise cyan beam: straight symmetric bands, a hard white core, two bright nodes racing upward; tiles top to bottom.",
  tags: ["dsrl", "beam", "loop", "tile"],
  size: [12, 32], origin: [6, 16], duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  paint(p, -6, -16, 6, 16, (x, y) => {
    const ax = Math.abs(x);
    const core = 1.2 + 0.5 * pulse;
    if (ax < core) return [WHITE, 1];
    if (ax < core + 1.2) return [C[3], 1];
    if (ax < 4) return [C[2], 1];
    if (ax < 5) return [C[1], 0.9];
    return [C[1], 0.35];
  });
  paint(p, -6, -16, 6, 16, (x, y) => {
    const ax = Math.abs(x);
    if (ax < 1.5 || ax >= 4.5) return null;
    let q = ((y + 16) / 16 + k) % 1; if (q < 0) q += 1;     // 한 조각에 마디 둘
    const d = Math.min(q, 1 - q) / 0.22;
    if (d >= 1) return null;
    return [C[3], 0.7 * (0.5 + 0.5 * Math.cos(d * Math.PI))];
  });
}
