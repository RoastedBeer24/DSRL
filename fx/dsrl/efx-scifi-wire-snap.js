// 와이어 개조병: 느슨한 줄이 팽팽해지는 순간 (줄 시작점). 오른쪽을 본다(게임이 줄 방향으로 돌린다).
// 줄이 "팅" 하고 떨리며(옆으로 출렁이다 빠르게 잦아드는 물결) 밝아지고, 하얀 빛 펄스가 줄을 따라 앞으로 달려 나가며,
// 시작점에서 불티가 튀고 작은 고리가 번진다. 0.35초. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL scifi wire snap", desc: "A wire snapping taut, facing right: the line twangs (a sideways ripple dying fast) and brightens, a white pulse races along it, sparks and a small ring at the anchor.",
  tags: ["dsrl", "scifi", "one-shot"],
  size: [168, 60], density: 2, origin: [22, 30], duration: 0.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#14181f", "#4a5468", "#a8b4c8", "#e8eef8", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  const L = 68, amp = 3.5 * Math.exp(-t * 14);                  // 떨림 크기: 빠르게 잦아든다
  const pulse = 70 * ease.outCubic(Math.min(1, t / 0.22));      // 펄스 머리 자리
  const fade = k < 0.4 ? 1 : Math.max(0, 1 - (k - 0.4) / 0.5);
  for (let x = 0; x <= L; x += 0.5) {
    const env = Math.sin(Math.PI * x / L);                     // 양끝은 묶여 있다
    const y = amp * env * Math.sin(x * 0.28 - t * 90);
    const dp = pulse - x;                                       // 펄스 뒤쪽 거리
    let c = C[2], a = 0.55 * fade * (1 - x / L * 0.6);
    if (dp >= 0 && dp < 14) { c = dp < 2 ? WHITE : dp < 6 ? C[4] : C[3]; a = Math.max(a, (1 - dp / 14) * fade + 0.2); }
    p.blend(x, y, c, Math.min(1, a));
  }
  // 시작점: 섬광, 고리, 불티
  if (t < 0.07) { const f = 1 - t / 0.07; p.disc(0, 0, 2 + 2 * f, WHITE, 0.95); p.disc(0, 0, 4 + 2 * f, C[3], 0.35 * f); }
  const u = Math.min(1, t / 0.2);
  if (u < 1) sring(p, 2 + 7 * ease.outExpo(u), 0.9, u < 0.3 ? WHITE : C[3], 0.8 * (1 - u));
  for (let i = 0; i < 6; i++) {
    const a = R.range(-2.4, 2.4), v = R.range(10, 18), life = R.range(0.5, 0.85), s = Math.min(1, k / life);
    if (s >= 1) continue;
    const d = 2 + v * ease.outQuart(s), x = Math.cos(a) * d, y = Math.sin(a) * d;
    if (y < -12 || y > 12) continue;
    p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.6 * (1 - s));
  }
}
