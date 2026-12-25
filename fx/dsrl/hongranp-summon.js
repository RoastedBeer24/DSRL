// 홍란 '나와라!': 방망이 끝의 별이 번쩍 펴지고(네 갈래 반짝임), 둘레로 붉고 보랏빛 도는 도깨비 연기가 몽글 피어났다 흩어지며,
// 금빛 불티가 튄다. 도깨비불이 나타나는 자리. 0.45초. (색을 곱해 불똥·꺼짐에도 쓴다)
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran summon", desc: "A dokkaebi summon pop: a four-point star flashes open, puffy red-violet smoke blooms in a ring and drifts apart, gold sparks fly.",
  tags: ["dsrl", "dokkaebi", "smoke", "spawn", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 40], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a1450", "#8a2a6a", "#e0483e", "#ffc44a", "#fff0a8"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 연기 방울: 둥글게 부풀며 바깥으로 밀려나고 옅어진다
  for (let i = 0; i < 9; i++) {
    const a = i * TAU / 9 + R.range(-0.25, 0.25), d0 = R.range(3, 6), v = R.range(7, 11);
    const q = ease.outCubic(clamp(k / 0.85)), d = d0 + v * q;
    const cx = Math.cos(a) * d, cy = Math.sin(a) * d - 3 * q, r = (2.2 + R.range(0, 1.6)) * (0.6 + 0.8 * q) * (1 - 0.5 * k);
    const fade = 1 - ease.inQuad(clamp((k - 0.35) / 0.6));
    p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
      const dd = Math.hypot(x + 0.5 - cx, y + 0.5 - cy) / r;
      if (dd > 1) return;
      const c = dd < 0.45 && k < 0.35 ? C[3] : dd < 0.7 ? C[2] : i % 2 ? C[1] : C[0];
      p.blendPx(sx, sy, c, 0.85 * fade);
    });
  }
  // 네 갈래 별
  const L = 13 * Math.sin(Math.PI * clamp(k / 0.5));
  if (L > 0.5) for (let s = -L; s <= L; s += 0.5) {
    const a = 1 - Math.abs(s) / (L + 0.5), c = Math.abs(s) < L * 0.3 ? WHITE : C[4];
    p.blend(s, 0, c, a); p.blend(0, s, c, a);
    if (Math.abs(s) < L * 0.45) { p.blend(s * 0.7, s * 0.7, C[3], a * 0.7); p.blend(s * 0.7, -s * 0.7, C[3], a * 0.7); }
  }
  if (k < 0.2) p.disc(0, 0, 3 * (1 - k / 0.2), WHITE, 1);
  // 불티
  for (let i = 0; i < 8; i++) {
    const a = R.range(0, TAU), v = R.range(10, 18), life = R.range(0.5, 0.9), u = clamp(k / life);
    if (u >= 1) continue;
    const d = 3 + v * ease.outQuad(u);
    p.blend(Math.cos(a) * d, Math.sin(a) * d + 6 * u * u, u < 0.3 ? WHITE : C[3], 1 - u);
  }
}
