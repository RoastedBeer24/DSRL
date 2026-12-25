// 버스트 발동: 흰 섬광, 발밑에서 퍼지는 충격파 두 겹, 위쪽 부채꼴로 휘어 오르는 아홉 갈래 꼬리빛, 떠오르는 빛 알갱이.
// 꼬리빛은 흰 심지 → 하늘색 → 푸른 테로 또렷하고 양 끝이 가늘다. 끝은 진짜 알파로 옅어진다. 2배 밀도.
import { fit, ease, rand, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL burst", desc: "Burst cast: white flash, two shock rings, nine light tails curling up in a fan, rising motes.",
  tags: ["dsrl", "burst", "one-shot"], size: [400, 424], origin: [200, 240], density: 2, duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff", "#ff7aa8"], seed: 4 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn((x + 0.5) / 2, (y + 0.5) / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다
const wave = (r, rr, w, u) => { const e = rr - r; return e < -0.5 || e > w ? 0 : (e < 0.7 ? 1 : (1 - (e - 0.7) / w) ** 2 * 0.5) * Math.min(1, 1.5 - u * 1.5); };
const RINGS = [[0, 0.5, 86, 14, 3], [0.09, 0.58, 62, 9, 5]];   // [시작, 길이, 반지름, 자락, 색 번호]
export function draw(p, t, o) {
  const C = fit(o.palette, 6);
  if (t >= meta.duration * 0.97) return;
  const u = Math.min(1, t / 0.6), L = 114 * ease.outCubic(u), S = Math.max(0, 104 * u ** 1.9), W = 6.2 * (1 - u) ** 0.8 + 0.8, fade = Math.min(1, (1 - u) * 2.6);
  paint(p, -100, -120, 100, 92, (x, y) => {
    const r = Math.hypot(x, y);
    if (t < 0.09 && r < 26 * (1 - t / 0.09) + 5) return [WHITE, 1];
    if (u < 1 && y < 6 && r > S && r < L) {
      // 바깥 꼬리일수록 바깥으로 더 휘어 말린다
      const ang = Math.atan2(y, x) + Math.PI / 2, q = (r - S) / Math.max(1, L - S);
      for (let i = -4; i <= 4; i++) {
        const a = i * 0.3 + i * 0.075 * (r / 114) ** 2 + 0.05 * Math.sin(r / 16 - t * 9 + i * 1.7), perp = Math.abs(r * Math.sin(ang - a));
        const w = W * Math.sin(Math.PI * Math.min(1, q ** 0.8)) ** 0.8;
        if (perp < w && Math.abs(ang - a) < 1) { const v = perp / w; return [v < 0.34 && u < 0.7 ? WHITE : v < 0.62 ? C[3] : v < 0.85 ? C[2] : C[1], fade * (v > 0.85 ? 0.7 : 1)]; }
      }
    }
    let a = 0, c = 0;
    for (const [d, Ln, R, w, ci] of RINGS) { const q = (t - d) / Ln; if (q < 0 || q >= 1) continue; const v = wave(r, 6 + R * ease.outExpo(q), w * (1 - q) + 1.5, q); if (v > a) { a = v; c = q < 0.18 ? WHITE : C[ci]; } }
    if (a > 0.02) return [c, a];
  });
  for (let i = 0; i < 26; i++) {
    const v = t / meta.duration - rand(i, 1) * 0.3; if (v <= 0) continue;
    const a = -Math.PI / 2 + (rand(i, 2) - 0.5) * 2.9, d = (14 + 78 * rand(i, 3)) * ease.outCubic(Math.min(1, v * 1.3)) * 2, x = Math.cos(a) * d, y = Math.sin(a) * d - v * 30, al = Math.max(0, 1 - v / 0.7);
    if (y < -236) continue;
    p.blend(x, y, WHITE, al); for (const [ex, ey] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + ex, y + ey, i % 4 ? C[2] : C[5], al * 0.8);
  }
}
