// 저승 등불 거리: 사신의 낫 (낫의 호를 휘두를 때, 보스에서). 오른쪽을 본다(게임이 조준 방향으로 돌린다).
// 초승달 날이 한쪽 끝에서 반대쪽 끝으로 쓸고 지나가며 그려지고(하얀 날 끝, 분홍빛 몸, 가는 꼬리),
// 그은 자리가 혼 부스러기로 흩어지며 사라진다. 0.5초. 날은 반지름 26 안팎, 탄 줄보다 안쪽.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL underworld scythe", desc: "A reaper's crescent facing right: the blade sweeps from one tip to the other drawing a white-edged crescent, then the cut crumbles into drifting soul dust.",
  tags: ["dsrl", "slash", "scythe", "one-shot"],
  size: [128, 160], density: 2, origin: [32, 80], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#200a24", "#8a2a80", "#ff6ac0", "#ffc8ec", "#ffffff"], seed: 9, span: 2.3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, SP = o.span;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const A0 = -SP / 2, sweep = ease.outCubic(clamp(t / 0.14));       // 날이 지나간 정도
  const head = A0 + SP * sweep, fade = 1 - ease.inQuad(clamp((t - 0.14) / 0.3));
  const Ro = 28, Rin = 18;                                            // 바깥 날, 안쪽 등(가운데가 두껍다)
  if (fade > 0) p.each(-2, -Ro - 2, Ro + 2, Ro + 2, (x, y, sx, sy) => {
    const g = Math.atan2(y, x), d = Math.hypot(x, y);
    if (g < A0 || g > head) return;
    const u = (g - A0) / SP;                                          // 0 시작 끝 → 1 반대 끝
    const thick = Math.sin(Math.PI * u) ** 0.8;                       // 초승달: 가운데 두껍고 양끝 뾰족
    const inner = Ro - (Ro - Rin) * thick - 1;
    if (d > Ro || d < inner) return;
    const q = (d - inner) / (Ro - inner + 0.01);                      // 0 안 → 1 바깥 날
    const age = (head - g) / SP;                                      // 방금 지난 곳일수록 밝다
    const c = q > 0.82 ? WHITE : q > 0.62 ? C[3] : q > 0.25 ? C[2] : C[1];
    const al = fade * (q > 0.82 ? 1 : 0.6 + 0.35 * q) * (1 - Math.min(0.5, age));
    p.blendPx(sx, sy, c, al);
  });
  // 날 끝 섬광
  if (sweep < 1 || t < 0.18) {
    const hx = Math.cos(head) * (Ro - 1), hy = Math.sin(head) * (Ro - 1), f = 1 - clamp((t - 0.12) / 0.08);
    p.disc(hx, hy, 2 * f + 0.5, WHITE, f);
    p.glow(hx, hy, 8, C[3], 0.6 * f);
  }
  for (let i = 0; i <= 8; i++) {
    const g = A0 + SP * (i / 8) * sweep;
    p.light(Math.cos(g) * (Ro - 1), Math.sin(g) * (Ro - 1), C[2], 0.25 * fade);
  }
  // 혼 부스러기: 날 자리에서 바깥으로 흘러 나가며 옅어진다
  for (let i = 0; i < 14; i++) {
    const u = R.range(0.1, 0.9), g = A0 + SP * u, st = 0.1 + u * 0.06 + R.range(0, 0.06), life = R.range(0.22, 0.34);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = Ro - R.range(0, 4) + 9 * ease.outQuad(s), gg = g + 0.15 * s;
    p.blend(Math.cos(gg) * d, Math.sin(gg) * d, s < 0.35 ? WHITE : C[3], 0.9 * (1 - s));
    p.blend(Math.cos(gg - 0.05) * (d - 1), Math.sin(gg - 0.05) * (d - 1), C[2], 0.5 * (1 - s));
  }
}
