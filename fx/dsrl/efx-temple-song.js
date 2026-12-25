// 가라앉은 신전: 노랫소리 물결 (리라가 음표 고리를 부를 때). 출렁이는 두 겹의 소리 고리가 퍼지고,
// 네 꼭지 반짝임이 고리를 타고 흩어진다. 음표 탄과 헷갈리지 않게 음표 모양은 그리지 않는다. 0.6초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 네 꼭지 반짝임 (진짜 알파로): 가운데 하양, 팔 끝으로 갈수록 색이 짙고 옅어진다
const twinkle = (p, x, y, arm, c, a) => {
  p.blend(x, y, WHITE, a);
  for (let d = 1; d <= arm; d++) {
    const q = d / (arm + 1);
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + dx * d, y + dy * d, q < 0.5 ? WHITE : c, a * (1 - q));
  }
};

// 출렁이는 고리: 반지름이 각도에 따라 물결친다
const wring = (p, r, amp, n, ph, w, c, a) => p.each(-r - amp - w - 1, -r - amp - w - 1, r + amp + w + 1, r + amp + w + 1, (x, y, sx, sy) => {
  const g = Math.atan2(y, x), rr = r + amp * Math.sin(g * n + ph);
  const d = Math.abs(Math.hypot(x, y) - rr);
  if (d < w) p.blendPx(sx, sy, c(g), a * (1 - d / w));
});

export const meta = {
  name: "DSRL temple song", desc: "A sung wave: two rippling sound rings spreading from the singer, four-point glints riding out on them.",
  tags: ["dsrl", "sound", "wave", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a24", "#8a2a70", "#ff7ad8", "#ffc8f0", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 숨을 들이켠 듯한 짧은 빛
  if (t < 0.1) {
    const f = 1 - t / 0.1;
    p.disc(0, 0, 3 + 2 * f, WHITE, 0.8 * f);
    p.glow(0, 0, 12, C[3], 0.6 * f);
  }
  // 두 겹의 소리 고리 (둘째는 조금 늦고 반대로 출렁인다)
  for (let j = 0; j < 2; j++) {
    const u = clamp((t - j * 0.1) / 0.45);
    if (u <= 0 || u >= 1) continue;
    const r = 5 + 23 * ease.outCubic(u), amp = 1.6 * (1 - u * 0.5);
    wring(p, r, amp, 8, (j ? -1 : 1) * t * 14 + j, u < 0.2 ? 1.6 : 1.2, (g) => (Math.sin(g * 8 + t * 14) > 0.6 ? WHITE : j ? C[2] : C[3]), (1 - u) * (j ? 0.6 : 0.9));
  }
  // 반짝임: 고리를 타고 나가며 깜빡인다
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.4, 0.4), st = R.range(0.03, 0.15), v = R.range(18, 26);
    const s = clamp((t - st) / 0.42);
    if (s <= 0 || s >= 1) continue;
    const d = 6 + v * ease.outCubic(s), arm = 2.5 * (1 - s) + (Math.sin(t * 40 + i) > 0 ? 0.6 : 0);
    twinkle(p, Math.cos(a) * d, Math.sin(a) * d, Math.round(arm), C[3], 1 - s * s);
    p.light(Math.cos(a) * d, Math.sin(a) * d, C[2], 0.25 * (1 - s));
  }
}
