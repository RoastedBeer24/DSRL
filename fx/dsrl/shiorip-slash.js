// 시오리 낫 베기(한 번): 시오리 앞(오른쪽)을 크게 쓸고 지나가는 사신의 낫 자국. 기준점은 시오리.
// 날 끝이 한쪽 끝에서 반대쪽 끝으로 0.1초 만에 쓸며 흰 날·연파랑 몸·파랑 꼬리로 이어진 넓은 초승달을 그리고,
// 안쪽에 흐르는 속도선과 붉은 실 한 줄이 남는다. 그은 자리는 혼 부스러기로 풀려 바깥으로 흩어지며 사라진다. 0.34초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori slash", desc: "A reaper's wide scythe sweep in front of the wielder (facing right): the blade tip races from one end to the other, leaving a broad crescent with a white edge, pale-blue body and blue smear lines, a crimson thread inside, then it unravels into drifting soul dust.",
  tags: ["dsrl", "slash", "scythe", "soul", "one-shot"],
  size: [136, 216], density: 2, origin: [20, 108], duration: 0.34, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], red: "#ff4a6a", seed: 5, span: 2.5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, SP = o.span;
  if (t / D >= 0.97) return;
  const R = new Rng(o.seed);
  const A0 = -SP / 2, sw = ease.outCubic(clamp(t / 0.1));
  const head = A0 + SP * sw;
  const fade = 1 - ease.inQuad(clamp((t - 0.12) / 0.2));
  const tail = A0 + SP * ease.inOutQuad(clamp((t - 0.05) / 0.25));   // 꼬리가 날 끝을 뒤쫓으며 지워진다
  const Ro = 46, Rin = 28;
  if (fade > 0) p.each(-4, -Ro - 2, Ro + 2, Ro + 2, (x, y, sx, sy) => {
    const g = Math.atan2(y, x), d = Math.hypot(x, y);
    if (g < tail || g > head) return;
    // 휘두른 바람: 날 안쪽 부채꼴에 옅은 푸른 기운
    if (d < Ro - 18 && d > 12) {
      const w = (d - 12) / (Ro - 30);
      if ((head - g) / SP < 0.45) p.blendPx(sx, sy, C[1], 0.22 * fade * w * (1 - (head - g) / SP / 0.45));
      return;
    }
    const u = (g - A0) / SP;
    const age = (head - g) / SP;                                 // 방금 지난 곳일수록 0
    const thick = Math.sin(Math.PI * u) ** 0.75;
    const inner = Ro - (Ro - Rin) * thick * (1 - 0.35 * age) - 1;
    if (d > Ro || d < inner) return;
    const q = (d - inner) / (Ro - inner + 0.01);               // 0 안 → 1 바깥 날
    // 속도선: 안쪽 몸에 반지름 방향으로 띠가 진다
    const streak = Math.sin(d * 1.3 + u * 3) > 0.55 && q < 0.7;
    let c = q > 0.86 ? WHITE : q > 0.66 ? C[3] : q > 0.3 ? (streak ? C[3] : C[2]) : C[1];
    if (Math.abs(d - (Ro - 7)) < 0.6 && u > 0.12 && u < 0.88 && age < 0.6) c = hex(o.red);
    const tl = clamp((g - tail) / 0.5);                         // 꼬리 끝은 옅게 녹아든다
    const al = fade * (q > 0.86 ? 1 : 0.5 + 0.45 * q) * (1 - 0.5 * Math.min(1, age * 1.4)) * Math.pow(tl, 0.6);
    p.blendPx(sx, sy, c, al);
  });
  // 날 끝: 지나가는 동안 흰 섬광과 짧은 꼬리
  if (t < 0.14) {
    const f = 1 - clamp((t - 0.09) / 0.05);
    const hx = Math.cos(head) * (Ro - 2), hy = Math.sin(head) * (Ro - 2);
    p.disc(hx, hy, 2.2 * f + 0.6, WHITE, f);
    for (let j = 1; j <= 4; j++) {
      const g = head - j * 0.05;
      p.blend(Math.cos(g) * (Ro - 1), Math.sin(g) * (Ro - 1), j < 2 ? WHITE : C[3], f * (1 - j / 5));
    }
  }
  // 혼 부스러기: 날 자리에서 바깥으로 흘러 나가며 옅어진다
  for (let i = 0; i < 22; i++) {
    const u = R.range(0.08, 0.92), g = A0 + SP * u, st = 0.05 + u * 0.06 + R.range(0, 0.06), life = R.range(0.16, 0.26);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1 || g > head + 0.05) continue;
    const d = Ro - R.range(0, 8) + 10 * ease.outQuad(s), gg = g + R.range(-0.1, 0.2) * s;
    p.blend(Math.cos(gg) * d, Math.sin(gg) * d, s < 0.3 ? WHITE : C[3], 0.95 * (1 - s));
    p.blend(Math.cos(gg - 0.04) * (d - 1.2), Math.sin(gg - 0.04) * (d - 1.2), C[2], 0.55 * (1 - s));
  }
}
