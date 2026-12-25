// 멜리사: 독침 찌르기 (0.35초. 원점이 홀 끝, 오른쪽으로 찌른다). 홀 끝의 독침이 앞으로 내지르는 순간.
// 하얀 섬광과 함께 날카로운 빛 가시가 앞으로 쭉 뻗고(끝이 가늘다), 가시 둘레로 바람을 가르는 속도선, 끝에서 작은 충격 고리.
// 색: palette(호박 금, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa sting thrust", desc: "A stinger thrust facing right: a white flash, a sharp tapering spike of light shooting forward, speed lines splitting the air around it, a small shock ring at the tip.",
  tags: ["dsrl", "melee", "projectile", "one-shot"],
  size: [144, 52], density: 2, origin: [12, 26], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a2a04", "#c0600a", "#ffa820", "#ffe080", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  const ext = ease.outExpo(clamp(t / 0.08));
  const fade = 1 - ease.inQuad(clamp((t - 0.08) / 0.25));
  const L = 60 * ext;
  // 빛 가시: 뿌리가 두껍고 끝으로 가늘다
  p.each(0, -5, L + 1, 5, (x, y, sx, sy) => {
    if (x > L) return;
    const u = x / Math.max(1, L), hw = 3.2 * (1 - u) + 0.3;
    const d = Math.abs(y);
    if (d > hw + 0.6) return;
    p.blendPx(sx, sy, d < hw * 0.35 ? WHITE : d < hw ? C[3] : C[1], fade * (d > hw ? 0.6 : 1));
  });
  p.light(L * 0.5, 0, C[2], 0.5 * fade);
  // 끝의 충격 고리
  const rk = clamp((t - 0.06) / 0.22);
  if (rk > 0 && rk < 1) {
    const r = 2 + 7 * ease.outCubic(rk);
    p.each(L - r - 1, -r - 1, L + r + 1, r + 1, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot((x - L) * 1.6, y) - r);
      if (d < 0.8) p.blendPx(sx, sy, rk < 0.3 ? WHITE : C[3], (1 - rk) * 0.9);
    });
  }
  // 속도선
  const R = rng(o.seed);
  for (let i = 0; i < 7; i++) {
    const y = R.range(-9, 9), x0 = R.range(4, 30), ln = R.range(10, 26), st = R.range(0, 0.06);
    const q = clamp((t - st) / 0.25);
    if (q <= 0 || q >= 1) continue;
    const xs = x0 + q * 18;
    p.line(xs, y, xs + ln * (1 - q), y, Math.abs(y) < 4 ? C[3] : C[2], (1 - q) * 0.8);
  }
  // 뿌리의 섬광
  if (t < 0.07) p.disc(0, 0, 5, WHITE, 0.9);
  p.light(0, 0, C[3], 0.6 * (1 - k));
}
