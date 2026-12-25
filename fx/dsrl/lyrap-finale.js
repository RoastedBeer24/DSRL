// 리라 버스트 '앙코르 콘서트'의 피날레: 빛가루가 가운데로 모여 하트가 부풀고, 하얗게 번쩍인 뒤
// 분홍·청록 두 겹 하트 테가 크게 퍼진다. 작은 하트·음표·별이 사방으로 터져 나가 느려지며 팔랑 떨어지고, 네 갈래 반짝이가 여기저기 켜졌다 꺼진다. 1초.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { heartSdf } from "../pickups/_lib.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra encore finale", desc: "Sparkles rush in and a heart swells at the center, flashes white, then a double heart ring (pink and cyan) blasts outward; little hearts, notes and stars burst out, slow and flutter down, four-ray glints wink everywhere.",
  tags: ["dsrl", "music", "explosion", "one-shot"],
  size: [288, 288], density: 2, origin: [144, 144], duration: 1.0, loop: false, fps: 30, bg: "dark",
  // 짙은 분홍, 분홍, 연분홍, 청록, 연보라, 금
  options: { palette: ["#a8206a", "#ff4a9a", "#ffb0d8", "#6af0ff", "#b89aff", "#ffe07a"], seed: 11 },
};

const MINI = [[-1, -1], [1, -1], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [-1, 1], [0, 1], [1, 1], [0, 2]];
const NOTE = [[1, -4], [1, -3], [1, -2], [1, -1], [2, -4], [3, -3], [-1, 0], [0, 0], [1, 0], [-1, 1], [0, 1]];
const heartRing = (p, W, th, c, a) => {
  const Wi = W - th, R = W * 1.3 + 2;
  p.each(-R, -R, R, R, (x, y, px, py) => {
    if (heartSdf(x + 0.5, y + 0.5, 0, 2, W, W * 0.9) > 0 || heartSdf(x + 0.5, y + 0.5, 0, 2, Wi, Wi * 0.9) <= 0) return;
    p.blendPx(px, py, c, a);
  });
};
const glint = (p, x, y, L, c, a) => { p.blend(x, y, WHITE, a); for (let d = 1; d <= L; d++) { const k = a * (1 - d / (L + 1)); p.blend(x + d, y, c, k); p.blend(x - d, y, c, k); p.blend(x, y + d, c, k); p.blend(x, y - d, c, k); } };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration;
  if (k >= 0.98) return;
  const R = new Rng(o.seed), POP = 0.2;
  if (k < POP) {
    const u = k / POP;
    // 모여드는 빛가루
    for (let i = 0; i < 18; i++) {
      const a = i * TAU / 18 + R.range(-0.2, 0.2), d0 = R.range(40, 64), d = d0 * (1 - ease.inQuad(u));
      const x = Math.cos(a) * d, y = Math.sin(a) * d;
      p.blend(x, y, WHITE, 0.9); p.blend(x + Math.cos(a) * 2, y + Math.sin(a) * 2, C[i % 2 ? 3 : 2], 0.7);
    }
    // 부푸는 하트
    const W = 3 + 11 * ease.inCubic(u);
    p.each(-20, -20, 20, 20, (x, y, px, py) => {
      const d = heartSdf(x + 0.5, y + 0.5, 0, 2, W, W * 0.9); if (d > 0) return;
      p.blendPx(px, py, -d < 1 ? C[0] : -d < 2.5 ? C[1] : u > 0.7 ? WHITE : C[2], 1);
    });
    return;
  }
  const s = (k - POP) / (1 - POP);
  // 번쩍임: 흰 하트가 한두 칸 크게
  if (s < 0.1) {
    const W = 15 + 30 * s;
    p.each(-40, -40, 40, 40, (x, y, px, py) => { if (heartSdf(x + 0.5, y + 0.5, 0, 2, W, W * 0.9) <= 0) p.blendPx(px, py, s < 0.05 ? WHITE : C[2], 1 - s * 6); });
  }
  // 두 겹 하트 테
  const w1 = 14 + 50 * ease.outCubic(clamp(s / 0.7)), w2 = 10 + 42 * ease.outCubic(clamp((s - 0.06) / 0.7));
  const f1 = 1 - ease.inQuad(clamp(s / 0.75)), f2 = 1 - ease.inQuad(clamp((s - 0.06) / 0.75));
  if (f1 > 0) heartRing(p, w1, 2.2 * f1 + 0.8, s < 0.15 ? WHITE : C[1], f1);
  if (f2 > 0 && s > 0.06) heartRing(p, w2, 1.6 * f2 + 0.6, s < 0.2 ? WHITE : C[3], f2 * 0.9);
  // 터져 나가는 하트·음표·별
  for (let i = 0; i < 30; i++) {
    const a = R.range(0, TAU), v = R.range(30, 62), life = R.range(0.6, 1.0), kind = i % 3;
    const q = clamp(s / life); if (q >= 1) continue;
    const d = 6 + v * ease.outQuart(q), x = Math.round(Math.cos(a) * d + Math.sin(q * 10 + i) * 2 * q), y = Math.round(Math.sin(a) * d + 14 * q * q);
    const fade = 1 - q * q, col = q < 0.12 ? WHITE : [C[1], C[3], C[5], C[4], C[2]][i % 5];
    if (kind === 0) for (const [mx, my] of MINI) p.blend(x + mx, y + my, col, fade);
    else if (kind === 1) for (const [mx, my] of NOTE) p.blend(x + mx, y + my, col, fade);
    else glint(p, x, y, 2, col, fade);
  }
  // 네 갈래 반짝이
  for (let i = 0; i < 9; i++) {
    const at = R.range(0.05, 0.6), a = R.range(0, TAU), d = R.range(12, 58), g = Math.sin(clamp((s - at) / 0.25) * Math.PI);
    if (g > 0.05) glint(p, Math.cos(a) * d, Math.sin(a) * d, Math.round(2 + 3 * g), i % 2 ? C[3] : C[5], g);
  }
}
