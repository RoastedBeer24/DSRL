// 장검 베기: 위(-y)를 향한 넓은 초승달. 왼쪽에서 오른쪽으로 벤다(반대는 게임이 뒤집는다). 판정 반지름 80, 0.3초. 은빛 날끝, 뒤로 녹색 바람과 잎.
import { fit, ease, clamp, Rng, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL sieglinde slash", desc: "A wide upward crescent of a longsword, left to right: razor silver edge, layered green wind behind, a few silver leaves.",
  tags: ["dsrl", "dragon", "slash", "one-shot"], size: [352, 224], density: 2, origin: [176, 192], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c3028", "#34d69a", "#8cffd2", "#dcfff2", "#ffffff"], seed: 5 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = new Rng(o.seed), k = t / meta.duration;
  if (k >= 0.95) return;
  const A0 = -Math.PI / 2 - 1.3, SP = 2.6, f = ease.outCubic(clamp(k / 0.42)), tail = clamp((k - 0.25) / 0.7) ** 1.3;
  p.each(-86, -92, 86, 14, (x, y, sx, sy) => {
    const r = Math.hypot(x, y * 1.06), a = Math.atan2(y, x), u = (a - A0) / SP;
    if (u < tail * 0.92 || u > f) return;
    const v = (u - tail * 0.92) / Math.max(0.01, f - tail * 0.92);           // 0 꼬리 → 1 날끝
    const out = 81 - 9 * (1 - v) ** 2, e = out - r;
    if (e < 0) { if (e > -2.4) p.blendPx(sx, sy, C[2], (1 + e / 2.4) * 0.5 * v); return; }
    const body = Math.sin(Math.PI * clamp(v * 0.72 + 0.2)) * v ** 0.5, th = 13 * body * (1 - tail * 0.7);
    if (e < th * 0.4) { p.blendPx(sx, sy, C[4], 1); return; }
    if (e < th) { p.blendPx(sx, sy, e < th * 0.7 ? C[3] : C[2], 0.96); return; }
    // 칼이 지나간 면: 몸 쪽(반지름 26)까지 쓸리는 바람결. 날끝에 가까울수록 짙다
    const q = (e - th) / Math.max(1, out - 26 - th); if (q > 1) return;
    const st = Math.sin(r * 0.62 + 1.3 * Math.sin(a * 3 + 1)) + 0.7 * Math.sin(r * 1.7 + a * 2.2), al = v ** 1.6 * (1 - q) ** 0.8 * (1 - tail) ** 0.7;
    if (st > 0.75 - v * 0.7) p.blendPx(sx, sy, q < 0.3 ? C[2] : C[1], 0.85 * al); else p.blendPx(sx, sy, C[1], 0.3 * al);
  });
  for (let i = 0; i < 9; i++) {
    const u = R.range(0.1, 0.95), s = clamp((k - u * 0.35) / 0.55); if (s <= 0 || s >= 1) continue;
    const a = A0 + SP * (u + 0.12 * s), d = R.range(62, 80) + 8 * s, x = Math.cos(a) * d, y = Math.sin(a) * d, z = 3.1 * (1 - s), q = a + s * 4 + i;
    p.poly([[x + Math.cos(q) * z, y + Math.sin(q) * z], [x - Math.sin(q) * z * 0.5, y + Math.cos(q) * z * 0.5], [x - Math.cos(q) * z, y - Math.sin(q) * z], [x + Math.sin(q) * z * 0.5, y - Math.cos(q) * z * 0.5]], i % 2 ? C[3] : C[2]);
  }
}
