// 와카모: 결계가 맺히는 순간 (0.9초). 원점이 결계 가운데. 크게 키워 쓴다.
// 둥근 고리 둘이 그려지며 사이에 부적 글자 점이 돌고, 안쪽에 여섯 꼭지 별이 그어졌다가 빛나며 사라진다.
import { fit, ease, WHITE, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL wakamo barrier", desc: "A shrine barrier draws itself: two rings trace around, glyph dots orbit between them, a hexagram is inscribed, flashes and fades.",
  tags: ["dsrl", "sigil", "holy", "one-shot"], size: [192, 192], density: 2, origin: [96, 96], duration: 0.9, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#3a3a8a", "#6a74c0", "#b0b8ff", "#e8c060", "#fff0b0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 1) return;
  const d = ease.outCubic(clamp(k / 0.5)), f = clamp((k - 0.7) / 0.3), a = 1 - f;
  const arc = (R, c) => { const n = Math.floor(96 * d); for (let i = 0; i < n; i++) { const th = i / 96 * TAU - Math.PI / 2; p.blend(Math.cos(th) * R, Math.sin(th) * R, c, a); } };
  arc(44, C[3]); arc(38, C[2]);
  for (let i = 0; i < 12; i++) {
    if (i / 12 > d) break;
    const th = i / 12 * TAU + k * 1.5;
    p.blend(Math.cos(th) * 41, Math.sin(th) * 41, i % 3 ? C[4] : WHITE, a);
  }
  const s = clamp((k - 0.25) / 0.4);
  if (s > 0) for (const r0 of [0, Math.PI / 3]) {
    const pts = [0, 1, 2].map(i => [Math.cos(r0 + i * TAU / 3 - Math.PI / 2) * 34, Math.sin(r0 + i * TAU / 3 - Math.PI / 2) * 34]);
    for (let i = 0; i < 3; i++) {
      const A = pts[i], B = pts[(i + 1) % 3], e = clamp(s * 3 - i);
      if (e > 0) p.line(A[0], A[1], A[0] + (B[0] - A[0]) * e, A[1] + (B[1] - A[1]) * e, C[3], a);
    }
  }
  if (k > 0.6 && k < 0.85) p.glow(0, 0, 30, C[2], 0.35 * (1 - Math.abs(k - 0.72) / 0.13));
}
